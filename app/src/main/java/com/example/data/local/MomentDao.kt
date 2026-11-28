package com.example.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import kotlinx.coroutines.flow.Flow

@Dao
interface MomentDao {
  @Query("SELECT * FROM media_items WHERE isDeleted = 0 AND isInVault = 0 ORDER BY dateTakenMillis DESC")
  fun observeGalleryMedia(): Flow<List<MediaItemEntity>>

  @Query("SELECT * FROM media_items WHERE isDeleted = 0 AND isInVault = 1 ORDER BY dateTakenMillis DESC")
  fun observeVaultMedia(): Flow<List<MediaItemEntity>>

  @Query("SELECT * FROM media_items WHERE isDeleted = 1 ORDER BY deletedAtMillis DESC")
  fun observeDeletedMedia(): Flow<List<MediaItemEntity>>

  @Query("SELECT * FROM media_items WHERE id = :id LIMIT 1")
  fun observeMediaById(id: String): Flow<MediaItemEntity?>

  @Query("SELECT * FROM media_items WHERE id = :id LIMIT 1")
  suspend fun getMediaById(id: String): MediaItemEntity?

  @Query("SELECT * FROM media_items")
  suspend fun getAllMediaSnapshot(): List<MediaItemEntity>

  @Query("SELECT COUNT(*) FROM media_items")
  suspend fun getMediaCount(): Int

  @Transaction
  @Query("SELECT * FROM albums ORDER BY createdAtMillis DESC")
  fun observeAlbumsWithMedia(): Flow<List<AlbumWithMedia>>

  @Query("SELECT mediaId FROM album_media_cross_ref WHERE albumId = :albumId")
  suspend fun getMediaIdsForAlbum(albumId: String): List<String>

  @Insert(onConflict = OnConflictStrategy.REPLACE)
  suspend fun insertMedia(items: List<MediaItemEntity>)

  @Insert(onConflict = OnConflictStrategy.REPLACE)
  suspend fun insertMediaItem(item: MediaItemEntity)

  @Insert(onConflict = OnConflictStrategy.REPLACE)
  suspend fun insertAlbums(albums: List<AlbumEntity>)

  @Insert(onConflict = OnConflictStrategy.REPLACE)
  suspend fun insertAlbum(album: AlbumEntity)

  @Insert(onConflict = OnConflictStrategy.IGNORE)
  suspend fun insertCrossRefs(refs: List<AlbumMediaCrossRef>)

  @Query("UPDATE media_items SET isFavorite = :favorite WHERE id = :id")
  suspend fun updateFavorite(id: String, favorite: Boolean)

  @Query("UPDATE media_items SET isDeleted = :deleted, deletedAtMillis = :deletedAtMillis WHERE id IN (:ids)")
  suspend fun updateDeletedState(ids: List<String>, deleted: Boolean, deletedAtMillis: Long?)

  @Query("UPDATE media_items SET isInVault = :inVault WHERE id IN (:ids)")
  suspend fun updateVaultState(ids: List<String>, inVault: Boolean)

  @Query("UPDATE media_items SET editsSerialized = :editsSerialized WHERE id = :id")
  suspend fun updateEdits(id: String, editsSerialized: String)

  @Query("DELETE FROM media_items WHERE id IN (:ids)")
  suspend fun deletePermanently(ids: List<String>)

  @Query("DELETE FROM media_items WHERE isDeleted = 1")
  suspend fun emptyTrash()

  @Query("DELETE FROM album_media_cross_ref WHERE mediaId IN (:ids)")
  suspend fun removeCrossRefsForMedia(ids: List<String>)
}
