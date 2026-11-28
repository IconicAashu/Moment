package com.example.data.model

import androidx.compose.ui.graphics.ColorMatrix
import kotlin.math.cos
import kotlin.math.sin

enum class MediaType {
  PHOTO,
  VIDEO,
}

enum class ThemeMode(val label: String) {
  LIGHT("Light Mode"),
  DARK("AMOLED Dark"),
  SYSTEM("System Default"),
}

enum class SortOrder(val label: String) {
  NEWEST_FIRST("Newest first"),
  OLDEST_FIRST("Oldest first"),
  LARGEST_FIRST("Largest size"),
}

enum class HomeFilterChip(val label: String) {
  ALL("All"),
  FAVORITES("Favorites"),
  VIDEOS("Videos"),
  RAW("RAW"),
}

enum class EmptyStateCategory(val label: String) {
  GALLERY("Gallery"),
  ALBUMS("Albums"),
  SEARCH("Search"),
  FAVORITES("Favorites"),
  RECENTLY_VIEWED("Recently Viewed"),
  PRIVATE_VAULT("Private Vault"),
}

enum class CropAspectRatio(val label: String, val ratio: Float?) {
  ORIGINAL("Free", null),
  SQUARE("1:1", 1f),
  FOUR_THREE("4:3", 4f / 3f),
  THREE_FOUR("3:4", 3f / 4f),
  SIXTEEN_NINE("16:9", 16f / 9f),
}

enum class FilmPreset(
  val id: String,
  val label: String,
  val saturation: Float = 1f,
  val contrast: Float = 1f,
  val warmth: Float = 0f,
  val exposure: Float = 0f,
  val tint: Float = 0f,
) {
  ORIGINAL("original", "Original"),
  TERRACOTTA("terracotta", "Terracotta", saturation = 1.15f, contrast = 1.1f, warmth = 0.25f, exposure = 0.05f),
  KODAK_WARM("kodak_warm", "Portra 400", saturation = 1.12f, contrast = 1.08f, warmth = 0.18f, exposure = 0.08f),
  MONOCHROME("monochrome", "Ilford B&W", saturation = 0f, contrast = 1.28f, warmth = 0f, exposure = 0.02f),
  KYOTO_NOIR("kyoto_noir", "Kyoto Noir", saturation = 0.55f, contrast = 1.32f, warmth = -0.15f, exposure = -0.08f),
  PASTEL_FILM("pastel_film", "Fuji Pastel", saturation = 0.88f, contrast = 0.92f, warmth = 0.1f, exposure = 0.12f, tint = 0.06f),
}

data class PhotoEdits(
  val exposure: Float = 0f,     // -1f .. 1f
  val contrast: Float = 0f,     // -1f .. 1f
  val highlights: Float = 0f,   // -1f .. 1f
  val shadows: Float = 0f,      // -1f .. 1f
  val warmth: Float = 0f,       // -1f .. 1f
  val saturation: Float = 0f,   // -1f .. 1f
  val tint: Float = 0f,         // -1f .. 1f
  val clarity: Float = 0f,      // -1f .. 1f
  val presetId: String = FilmPreset.ORIGINAL.id,
  val rotationDegrees: Int = 0, // 0, 90, 180, 270
  val flipHorizontal: Boolean = false,
  val flipVertical: Boolean = false,
  val cropAspectRatio: CropAspectRatio = CropAspectRatio.ORIGINAL,
) {
  fun hasChanges(): Boolean =
    exposure != 0f ||
      contrast != 0f ||
      highlights != 0f ||
      shadows != 0f ||
      warmth != 0f ||
      saturation != 0f ||
      tint != 0f ||
      clarity != 0f ||
      presetId != FilmPreset.ORIGINAL.id ||
      rotationDegrees != 0 ||
      flipHorizontal ||
      flipVertical ||
      cropAspectRatio != CropAspectRatio.ORIGINAL

  fun serialize(): String =
    listOf(
      exposure,
      contrast,
      highlights,
      shadows,
      warmth,
      saturation,
      tint,
      clarity,
      presetId,
      rotationDegrees,
      flipHorizontal,
      flipVertical,
      cropAspectRatio.name,
    ).joinToString("|")

  fun toColorMatrix(): ColorMatrix {
    val preset = FilmPreset.entries.firstOrNull { it.id == presetId } ?: FilmPreset.ORIGINAL
    val totalExposure = (exposure + preset.exposure).coerceIn(-1f, 1f)
    val totalContrast = (1f + contrast * 0.6f + clarity * 0.2f) * preset.contrast
    val totalSaturation = ((1f + saturation) * preset.saturation).coerceIn(0f, 2.2f)
    val totalWarmth = (warmth + preset.warmth).coerceIn(-1f, 1f)
    val totalTint = (tint + preset.tint).coerceIn(-1f, 1f)
    val shadowLift = shadows * 22f
    val highlightPull = highlights * 14f

    val translate = (totalExposure * 55f) + shadowLift + highlightPull + (1f - totalContrast) * 127.5f

    val contrastMatrix =
      ColorMatrix(
        floatArrayOf(
          totalContrast, 0f, 0f, 0f, translate,
          0f, totalContrast, 0f, 0f, translate,
          0f, 0f, totalContrast, 0f, translate,
          0f, 0f, 0f, 1f, 0f,
        )
      )

    val satMatrix = ColorMatrix().apply { setToSaturation(totalSaturation) }

    val rWarm = 1f + totalWarmth * 0.22f
    val bWarm = 1f - totalWarmth * 0.22f
    val gTint = 1f + totalTint * 0.16f
    val tempMatrix =
      ColorMatrix(
        floatArrayOf(
          rWarm, 0f, 0f, 0f, 0f,
          0f, gTint, 0f, 0f, 0f,
          0f, 0f, bWarm, 0f, 0f,
          0f, 0f, 0f, 1f, 0f,
        )
      )

    contrastMatrix.timesAssign(satMatrix)
    contrastMatrix.timesAssign(tempMatrix)
    return contrastMatrix
  }

  companion object {
    fun deserialize(raw: String): PhotoEdits {
      if (raw.isBlank()) return PhotoEdits()
      val parts = raw.split("|")
      if (parts.size < 13) return PhotoEdits()
      return runCatching {
        PhotoEdits(
          exposure = parts[0].toFloat(),
          contrast = parts[1].toFloat(),
          highlights = parts[2].toFloat(),
          shadows = parts[3].toFloat(),
          warmth = parts[4].toFloat(),
          saturation = parts[5].toFloat(),
          tint = parts[6].toFloat(),
          clarity = parts[7].toFloat(),
          presetId = parts[8],
          rotationDegrees = parts[9].toInt(),
          flipHorizontal = parts[10].toBoolean(),
          flipVertical = parts[11].toBoolean(),
          cropAspectRatio = CropAspectRatio.valueOf(parts[12]),
        )
      }.getOrDefault(PhotoEdits())
    }
  }
}

data class MediaItem(
  val id: String,
  val title: String,
  val subtitle: String,
  val uriString: String? = null,
  val drawableName: String? = null,
  val mediaType: MediaType = MediaType.PHOTO,
  val dateTakenMillis: Long,
  val dateGroupLabel: String,
  val displayDate: String,
  val width: Int,
  val height: Int,
  val fileSizeBytes: Long,
  val durationSeconds: Int = 0,
  val formatLabel: String = "HEIC",
  val cameraModel: String = "Pixel 8 Pro",
  val lensInfo: String = "24mm ƒ/1.7",
  val aperture: String = "ƒ/1.7",
  val shutterSpeed: String = "1/500s",
  val iso: String = "ISO 64",
  val locationName: String = "Kyoto, Japan",
  val latitude: Double = 35.0037,
  val longitude: Double = 135.7785,
  val tags: List<String> = emptyList(),
  val isFavorite: Boolean = false,
  val isInVault: Boolean = false,
  val isDeleted: Boolean = false,
  val deletedAtMillis: Long? = null,
  val isRaw: Boolean = false,
  val edits: PhotoEdits = PhotoEdits(),
) {
  val aspectRatio: Float
    get() = if (height > 0) width.toFloat() / height.toFloat() else 1f

  val formattedDuration: String
    get() {
      val mins = durationSeconds / 60
      val secs = durationSeconds % 60
      return "%d:%02d".format(mins, secs)
    }

  val formattedFileSize: String
    get() {
      val mb = fileSizeBytes / (1024.0 * 1024.0)
      return if (mb >= 100.0) "%.0f MB".format(mb) else "%.1f MB".format(mb)
    }

  val megapixelLabel: String
    get() {
      val mp = (width.toLong() * height.toLong()) / 1_000_000.0
      return "%.1f MP • %d × %d".format(mp.coerceAtLeast(1.0), width, height)
    }

  fun daysLeftInTrash(retentionDays: Int = 30, nowMillis: Long = System.currentTimeMillis()): Int {
    val deletedAt = deletedAtMillis ?: return retentionDays
    val elapsedDays = ((nowMillis - deletedAt) / (1000L * 60L * 60L * 24L)).toInt()
    return (retentionDays - elapsedDays).coerceIn(1, retentionDays)
  }
}

data class Album(
  val id: String,
  val title: String,
  val description: String,
  val coverMediaId: String?,
  val createdAtMillis: Long,
  val mediaCount: Int = 0,
  val coverDrawableName: String? = null,
  val coverUriString: String? = null,
)
