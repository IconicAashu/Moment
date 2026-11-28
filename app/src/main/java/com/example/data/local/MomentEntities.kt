package com.example.data.local

import androidx.room.Embedded
import androidx.room.Entity
import androidx.room.Index
import androidx.room.Junction
import androidx.room.PrimaryKey
import androidx.room.Relation
import com.example.data.model.Album
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.data.model.PhotoEdits

@Entity(tableName = "media_items")
data class MediaItemEntity(
  @PrimaryKey val id: String,
  val title: String,
  val subtitle: String,
  val uriString: String?,
  val drawableName: String?,
  val mediaType: String,
  val dateTakenMillis: Long,
  val dateGroupLabel: String,
  val displayDate: String,
  val width: Int,
  val height: Int,
  val fileSizeBytes: Long,
  val durationSeconds: Int,
  val formatLabel: String,
  val cameraModel: String,
  val lensInfo: String,
  val aperture: String,
  val shutterSpeed: String,
  val iso: String,
  val locationName: String,
  val latitude: Double,
  val longitude: Double,
  val tagsCsv: String,
  val isFavorite: Boolean,
  val isInVault: Boolean,
  val isDeleted: Boolean,
  val deletedAtMillis: Long?,
  val isRaw: Boolean,
  val editsSerialized: String,
) {
  fun toDomain(): MediaItem =
    MediaItem(
      id = id,
      title = title,
      subtitle = subtitle,
      uriString = uriString,
      drawableName = drawableName,
      mediaType = if (mediaType == MediaType.VIDEO.name) MediaType.VIDEO else MediaType.PHOTO,
      dateTakenMillis = dateTakenMillis,
      dateGroupLabel = dateGroupLabel,
      displayDate = displayDate,
      width = width,
      height = height,
      fileSizeBytes = fileSizeBytes,
      durationSeconds = durationSeconds,
      formatLabel = formatLabel,
      cameraModel = cameraModel,
      lensInfo = lensInfo,
      aperture = aperture,
      shutterSpeed = shutterSpeed,
      iso = iso,
      locationName = locationName,
      latitude = latitude,
      longitude = longitude,
      tags = if (tagsCsv.isBlank()) emptyList() else tagsCsv.split(",").map { it.trim() }.filter { it.isNotEmpty() },
      isFavorite = isFavorite,
      isInVault = isInVault,
      isDeleted = isDeleted,
      deletedAtMillis = deletedAtMillis,
      isRaw = isRaw,
      edits = PhotoEdits.deserialize(editsSerialized),
    )

  companion object {
    fun fromDomain(item: MediaItem): MediaItemEntity =
      MediaItemEntity(
        id = item.id,
        title = item.title,
        subtitle = item.subtitle,
        uriString = item.uriString,
        drawableName = item.drawableName,
        mediaType = item.mediaType.name,
        dateTakenMillis = item.dateTakenMillis,
        dateGroupLabel = item.dateGroupLabel,
        displayDate = item.displayDate,
        width = item.width,
        height = item.height,
        fileSizeBytes = item.fileSizeBytes,
        durationSeconds = item.durationSeconds,
        formatLabel = item.formatLabel,
        cameraModel = item.cameraModel,
        lensInfo = item.lensInfo,
        aperture = item.aperture,
        shutterSpeed = item.shutterSpeed,
        iso = item.iso,
        locationName = item.locationName,
        latitude = item.latitude,
        longitude = item.longitude,
        tagsCsv = item.tags.joinToString(","),
        isFavorite = item.isFavorite,
        isInVault = item.isInVault,
        isDeleted = item.isDeleted,
        deletedAtMillis = item.deletedAtMillis,
        isRaw = item.isRaw,
        editsSerialized = item.edits.serialize(),
      )
  }
}

@Entity(tableName = "albums")
data class AlbumEntity(
  @PrimaryKey val id: String,
  val title: String,
  val description: String,
  val coverMediaId: String?,
  val createdAtMillis: Long,
)

@Entity(
  tableName = "album_media_cross_ref",
  primaryKeys = ["albumId", "mediaId"],
  indices = [Index(value = ["mediaId"])],
)
data class AlbumMediaCrossRef(
  val albumId: String,
  val mediaId: String,
)

data class AlbumWithMedia(
  @Embedded val album: AlbumEntity,
  @Relation(
    parentColumn = "id",
    entityColumn = "id",
    associateBy = Junction(
      value = AlbumMediaCrossRef::class,
      parentColumn = "albumId",
      entityColumn = "mediaId",
    ),
  )
  val mediaItems: List<MediaItemEntity>,
) {
  fun toDomain(): Album {
    val activeItems = mediaItems.filter { !it.isDeleted && !it.isInVault }
    val cover =
      activeItems.firstOrNull { it.id == album.coverMediaId }
        ?: activeItems.firstOrNull()
    return Album(
      id = album.id,
      title = album.title,
      description = album.description,
      coverMediaId = cover?.id ?: album.coverMediaId,
      createdAtMillis = album.createdAtMillis,
      mediaCount = activeItems.size,
      coverDrawableName = cover?.drawableName,
      coverUriString = cover?.uriString,
    )
  }
}
