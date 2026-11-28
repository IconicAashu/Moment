package com.example.data.repository

import android.content.Context
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.OpenableColumns
import com.example.data.local.AlbumEntity
import com.example.data.local.AlbumMediaCrossRef
import com.example.data.local.MomentDao
import com.example.data.local.MomentDatabase
import com.example.data.local.MomentPreferences
import com.example.data.local.UserSettings
import com.example.data.model.Album
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.data.model.PhotoEdits
import com.example.data.model.SortOrder
import com.example.data.model.ThemeMode
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext

class MomentRepository(
  private val context: Context,
  private val dao: MomentDao,
  private val preferences: MomentPreferences,
) {
  val settingsFlow: Flow<UserSettings> = preferences.settingsFlow

  val galleryMediaFlow: Flow<List<MediaItem>> =
    dao.observeGalleryMedia().map { entities -> entities.map { it.toDomain() } }

  val vaultMediaFlow: Flow<List<MediaItem>> =
    dao.observeVaultMedia().map { entities -> entities.map { it.toDomain() } }

  val deletedMediaFlow: Flow<List<MediaItem>> =
    dao.observeDeletedMedia().map { entities -> entities.map { it.toDomain() } }

  val albumsFlow: Flow<List<Album>> =
    dao.observeAlbumsWithMedia().map { list -> list.map { it.toDomain() } }

  suspend fun ensureSeeded() {
    MomentDatabase.seedIfEmpty(dao)
  }

  fun observeMediaById(id: String): Flow<MediaItem?> =
    dao.observeMediaById(id).map { it?.toDomain() }

  suspend fun getMediaById(id: String): MediaItem? = dao.getMediaById(id)?.toDomain()

  suspend fun getAlbumMediaIds(albumId: String): List<String> = dao.getMediaIdsForAlbum(albumId)

  suspend fun toggleFavorite(id: String, currentFavorite: Boolean) {
    dao.updateFavorite(id, !currentFavorite)
  }

  suspend fun moveToTrash(ids: List<String>) {
    if (ids.isEmpty()) return
    dao.updateDeletedState(ids, deleted = true, deletedAtMillis = System.currentTimeMillis())
  }

  suspend fun restoreFromTrash(ids: List<String>) {
    if (ids.isEmpty()) return
    dao.updateDeletedState(ids, deleted = false, deletedAtMillis = null)
  }

  suspend fun deletePermanently(ids: List<String>) {
    if (ids.isEmpty()) return
    dao.removeCrossRefsForMedia(ids)
    dao.deletePermanently(ids)
  }

  suspend fun emptyTrash() {
    dao.emptyTrash()
  }

  suspend fun moveToVault(ids: List<String>, inVault: Boolean) {
    if (ids.isEmpty()) return
    dao.updateVaultState(ids, inVault)
  }

  suspend fun saveEdits(id: String, edits: PhotoEdits) {
    dao.updateEdits(id, edits.serialize())
  }

  suspend fun createAlbum(title: String, description: String, mediaIds: List<String>): Album {
    val albumId = "alb_${UUID.randomUUID().toString().take(8)}"
    val now = System.currentTimeMillis()
    val entity =
      AlbumEntity(
        id = albumId,
        title = title.trim().ifEmpty { "Untitled Collection" },
        description = description.trim(),
        coverMediaId = mediaIds.firstOrNull(),
        createdAtMillis = now,
      )
    dao.insertAlbum(entity)
    if (mediaIds.isNotEmpty()) {
      dao.insertCrossRefs(mediaIds.map { AlbumMediaCrossRef(albumId, it) })
    }
    return Album(
      id = albumId,
      title = entity.title,
      description = entity.description,
      coverMediaId = entity.coverMediaId,
      createdAtMillis = now,
      mediaCount = mediaIds.size,
    )
  }

  suspend fun addMediaToAlbum(albumId: String, mediaIds: List<String>) {
    if (mediaIds.isEmpty()) return
    dao.insertCrossRefs(mediaIds.map { AlbumMediaCrossRef(albumId, it) })
  }

  suspend fun importPickedUris(uris: List<Uri>): Int =
    withContext(Dispatchers.IO) {
      if (uris.isEmpty()) return@withContext 0
      val imported = mutableListOf<MediaItem>()
      val now = System.currentTimeMillis()
      val formatter = SimpleDateFormat("MMM d, yyyy • h:mm a", Locale.getDefault())

      uris.forEachIndexed { index, uri ->
        val mime = context.contentResolver.getType(uri) ?: "image/jpeg"
        val isVideo = mime.startsWith("video/")
        val ext =
          when {
            mime.contains("png") -> "png"
            mime.contains("mp4") -> "mp4"
            mime.contains("quicktime") -> "mov"
            mime.contains("dng") -> "dng"
            else -> "jpg"
          }
        val localFile = File(context.filesDir, "imported_${now}_$index.$ext")
        val copied =
          runCatching {
            context.contentResolver.openInputStream(uri)?.use { input ->
              FileOutputStream(localFile).use { output -> input.copyTo(output) }
            }
            localFile.exists() && localFile.length() > 0L
          }.getOrDefault(false)

        if (!copied) return@forEachIndexed

        var displayName = "Moment ${index + 1}"
        var fileSize = localFile.length()
        runCatching {
          context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
              val nameIdx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
              if (nameIdx >= 0) {
                displayName = cursor.getString(nameIdx)?.substringBeforeLast(".") ?: displayName
              }
              val sizeIdx = cursor.getColumnIndex(OpenableColumns.SIZE)
              if (sizeIdx >= 0 && !cursor.isNull(sizeIdx)) {
                fileSize = cursor.getLong(sizeIdx).coerceAtLeast(localFile.length())
              }
            }
          }
        }

        var width = 1080
        var height = 1080
        var durationSec = 0
        if (isVideo) {
          val retriever = MediaMetadataRetriever()
          runCatching {
            retriever.setDataSource(localFile.absolutePath)
            width =
              retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull()
                ?: 1920
            height =
              retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull()
                ?: 1080
            val durMs =
              retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
                ?: 0L
            durationSec = (durMs / 1000L).toInt().coerceAtLeast(1)
          }
          runCatching { retriever.release() }
        } else {
          val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
          BitmapFactory.decodeFile(localFile.absolutePath, opts)
          if (opts.outWidth > 0 && opts.outHeight > 0) {
            width = opts.outWidth
            height = opts.outHeight
          }
        }

        val item =
          MediaItem(
            id = "m_import_${UUID.randomUUID().toString().take(8)}",
            title = displayName,
            subtitle = if (isVideo) "Imported Video" else "Imported Photo",
            uriString = Uri.fromFile(localFile).toString(),
            drawableName = null,
            mediaType = if (isVideo) MediaType.VIDEO else MediaType.PHOTO,
            dateTakenMillis = now - index * 1000L,
            dateGroupLabel = "Today",
            displayDate = formatter.format(Date(now)),
            width = width,
            height = height,
            fileSizeBytes = fileSize,
            durationSeconds = durationSec,
            formatLabel = ext.uppercase(Locale.US),
            cameraModel = "Device Library",
            lensInfo = if (isVideo) "Video Capture" else "Photo Import",
            aperture = "ƒ/1.8",
            shutterSpeed = "1/250s",
            iso = "ISO 100",
            locationName = "On Device",
            tags = listOf("imported", if (isVideo) "video" else "photo"),
            isRaw = ext == "dng",
          )
        imported.add(item)
      }

      if (imported.isNotEmpty()) {
        dao.insertMedia(imported.map { com.example.data.local.MediaItemEntity.fromDomain(it) })
      }
      imported.size
    }

  suspend fun registerCapturedPhoto(file: File): MediaItem =
    withContext(Dispatchers.IO) {
      val now = System.currentTimeMillis()
      val formatter = SimpleDateFormat("MMM d, yyyy • h:mm a", Locale.getDefault())
      val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
      BitmapFactory.decodeFile(file.absolutePath, opts)
      val item =
        MediaItem(
          id = "m_cam_${UUID.randomUUID().toString().take(8)}",
          title = "Camera Capture",
          subtitle = "Shot on Device Camera",
          uriString = Uri.fromFile(file).toString(),
          drawableName = null,
          mediaType = MediaType.PHOTO,
          dateTakenMillis = now,
          dateGroupLabel = "Today",
          displayDate = formatter.format(Date(now)),
          width = opts.outWidth.takeIf { it > 0 } ?: 3024,
          height = opts.outHeight.takeIf { it > 0 } ?: 4032,
          fileSizeBytes = file.length().coerceAtLeast(512_000L),
          formatLabel = "JPEG",
          cameraModel = "Device Camera",
          lensInfo = "Main Lens • ƒ/1.8",
          locationName = "Current Location",
          tags = listOf("camera", "captured"),
        )
      dao.insertMediaItem(com.example.data.local.MediaItemEntity.fromDomain(item))
      item
    }

  suspend fun clearInternalImportCache(): Long =
    withContext(Dispatchers.IO) {
      var clearedBytes = 0L
      context.cacheDir.listFiles()?.forEach { file ->
        if (file.isFile) {
          clearedBytes += file.length()
          file.delete()
        }
      }
      clearedBytes
    }

  // Preferences delegation
  suspend fun setThemeMode(mode: ThemeMode) = preferences.setThemeMode(mode)
  suspend fun setGridColumns(columns: Int) = preferences.setGridColumns(columns)
  suspend fun setDynamicColor(enabled: Boolean) = preferences.setDynamicColor(enabled)
  suspend fun setAnimationsEnabled(enabled: Boolean) = preferences.setAnimationsEnabled(enabled)
  suspend fun setSortOrder(order: SortOrder) = preferences.setSortOrder(order)
  suspend fun setAutoPlayMuted(enabled: Boolean) = preferences.setAutoPlayMuted(enabled)
  suspend fun setShowHiddenMedia(enabled: Boolean) = preferences.setShowHiddenMedia(enabled)
  suspend fun setAutoAlbumGrouping(enabled: Boolean) = preferences.setAutoAlbumGrouping(enabled)
  suspend fun setVaultPin(pin: String, biometricEnabled: Boolean) = preferences.setVaultPin(pin, biometricEnabled)
  suspend fun setBiometricEnabled(enabled: Boolean) = preferences.setBiometricEnabled(enabled)
  suspend fun setHideSensitiveAlbums(enabled: Boolean) = preferences.setHideSensitiveAlbums(enabled)
  suspend fun setAutoPurgeDays(days: Int) = preferences.setAutoPurgeDays(days)
  suspend fun setOnboardingCompleted(completed: Boolean) = preferences.setOnboardingCompleted(completed)
  suspend fun addSearchQuery(query: String) = preferences.addSearchQuery(query)
  suspend fun clearSearchHistory() = preferences.clearSearchHistory()
  suspend fun recordRecentlyViewed(mediaId: String) = preferences.recordRecentlyViewed(mediaId)
}
