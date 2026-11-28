package com.example.ui

import android.app.Application
import android.net.Uri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.local.MomentDatabase
import com.example.data.local.MomentPreferences
import com.example.data.local.UserSettings
import com.example.data.local.sha256
import com.example.data.model.Album
import com.example.data.model.EmptyStateCategory
import com.example.data.model.HomeFilterChip
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.data.model.PhotoEdits
import com.example.data.model.SortOrder
import com.example.data.model.ThemeMode
import com.example.data.repository.MomentRepository
import java.io.File
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

data class MomentUiState(
  val isLoading: Boolean = true,
  val galleryMedia: List<MediaItem> = emptyList(),
  val vaultMedia: List<MediaItem> = emptyList(),
  val deletedMedia: List<MediaItem> = emptyList(),
  val albums: List<Album> = emptyList(),
  val settings: UserSettings = UserSettings(),
  val activeHomeFilter: HomeFilterChip = HomeFilterChip.ALL,
  val selectedMediaIds: Set<String> = emptySet(),
  val searchQuery: String = "",
  val searchFilterType: String = "All",
  val statusMessage: String? = null,
) {
  val filteredHomeMedia: List<MediaItem>
    get() {
      val base =
        when (activeHomeFilter) {
          HomeFilterChip.ALL -> galleryMedia
          HomeFilterChip.FAVORITES -> galleryMedia.filter { it.isFavorite }
          HomeFilterChip.VIDEOS -> galleryMedia.filter { it.mediaType == MediaType.VIDEO }
          HomeFilterChip.RAW -> galleryMedia.filter { it.isRaw }
        }
      return when (settings.sortOrder) {
        SortOrder.NEWEST_FIRST -> base.sortedByDescending { it.dateTakenMillis }
        SortOrder.OLDEST_FIRST -> base.sortedBy { it.dateTakenMillis }
        SortOrder.LARGEST_FIRST -> base.sortedByDescending { it.fileSizeBytes }
      }
    }

  val favoritesMedia: List<MediaItem>
    get() = galleryMedia.filter { it.isFavorite }

  val videoMedia: List<MediaItem>
    get() = galleryMedia.filter { it.mediaType == MediaType.VIDEO }

  val recentlyViewedMedia: List<MediaItem>
    get() {
      val byId = galleryMedia.associateBy { it.id }
      return settings.recentlyViewedIds.mapNotNull { byId[it] }
    }

  val searchResults: List<MediaItem>
    get() {
      val q = searchQuery.trim().lowercase()
      val pool =
        when (searchFilterType) {
          "Photos" -> galleryMedia.filter { it.mediaType == MediaType.PHOTO }
          "Videos" -> galleryMedia.filter { it.mediaType == MediaType.VIDEO }
          "RAW" -> galleryMedia.filter { it.isRaw }
          "Favorites" -> galleryMedia.filter { it.isFavorite }
          else -> galleryMedia
        }
      if (q.isEmpty()) return pool
      return pool.filter { item ->
        item.title.lowercase().contains(q) ||
          item.subtitle.lowercase().contains(q) ||
          item.locationName.lowercase().contains(q) ||
          item.cameraModel.lowercase().contains(q) ||
          item.formatLabel.lowercase().contains(q) ||
          item.tags.any { it.lowercase().contains(q) }
      }
    }

  val totalStorageBytes: Long
    get() = (galleryMedia + vaultMedia + deletedMedia).sumOf { it.fileSizeBytes }

  val photosStorageBytes: Long
    get() = galleryMedia.filter { it.mediaType == MediaType.PHOTO }.sumOf { it.fileSizeBytes }

  val videosStorageBytes: Long
    get() = galleryMedia.filter { it.mediaType == MediaType.VIDEO }.sumOf { it.fileSizeBytes }

  val trashStorageBytes: Long
    get() = deletedMedia.sumOf { it.fileSizeBytes }
}

class MomentViewModel(application: Application) : AndroidViewModel(application) {
  private val database = MomentDatabase.getInstance(application)
  private val preferences = MomentPreferences(application)
  val repository = MomentRepository(application, database.momentDao(), preferences)

  private val activeHomeFilter = MutableStateFlow(HomeFilterChip.ALL)
  private val selectedMediaIds = MutableStateFlow<Set<String>>(emptySet())
  private val searchQuery = MutableStateFlow("")
  private val searchFilterType = MutableStateFlow("All")
  private val statusMessage = MutableStateFlow<String?>(null)
  private val isSeeded = MutableStateFlow(false)

  private val _selectedAlbumFilterId = MutableStateFlow<String?>(null)
  val selectedAlbumFilterId: StateFlow<String?> = _selectedAlbumFilterId.asStateFlow()

  private val _selectedEmptyCategory = MutableStateFlow(EmptyStateCategory.PRIVATE_VAULT)
  val selectedEmptyCategory: StateFlow<EmptyStateCategory> = _selectedEmptyCategory.asStateFlow()

  init {
    viewModelScope.launch {
      repository.ensureSeeded()
      isSeeded.value = true
    }
  }

  val uiState: StateFlow<MomentUiState> =
    combine(
      repository.galleryMediaFlow,
      repository.vaultMediaFlow,
      repository.deletedMediaFlow,
      repository.albumsFlow,
      repository.settingsFlow,
    ) { gallery, vault, deleted, albums, settings ->
      MomentUiState(
        isLoading = !isSeeded.value,
        galleryMedia = gallery,
        vaultMedia = vault,
        deletedMedia = deleted,
        albums = albums,
        settings = settings,
      )
    }
      .combine(activeHomeFilter) { state, filter -> state.copy(activeHomeFilter = filter) }
      .combine(selectedMediaIds) { state, selected -> state.copy(selectedMediaIds = selected) }
      .combine(searchQuery) { state, q -> state.copy(searchQuery = q) }
      .combine(searchFilterType) { state, type -> state.copy(searchFilterType = type) }
      .combine(statusMessage) { state, msg -> state.copy(statusMessage = msg) }
      .stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000),
        initialValue = MomentUiState(),
      )

  fun clearStatusMessage() {
    statusMessage.value = null
  }

  fun showMessage(msg: String) {
    statusMessage.value = msg
  }

  fun setHomeFilter(chip: HomeFilterChip) {
    activeHomeFilter.value = chip
  }

  fun toggleSelection(mediaId: String) {
    val current = selectedMediaIds.value
    selectedMediaIds.value = if (mediaId in current) current - mediaId else current + mediaId
  }

  fun clearSelection() {
    selectedMediaIds.value = emptySet()
  }

  fun selectAllHome() {
    selectedMediaIds.value = uiState.value.filteredHomeMedia.map { it.id }.toSet()
  }

  fun toggleFavorite(item: MediaItem) {
    viewModelScope.launch {
      repository.toggleFavorite(item.id, item.isFavorite)
    }
  }

  fun favoriteSelected() {
    val ids = selectedMediaIds.value.toList()
    if (ids.isEmpty()) return
    viewModelScope.launch {
      val items = uiState.value.galleryMedia.filter { it.id in ids }
      items.forEach { if (!it.isFavorite) repository.toggleFavorite(it.id, false) }
      selectedMediaIds.value = emptySet()
      statusMessage.value = "${ids.size} item(s) added to Favorites"
    }
  }

  fun moveToTrash(ids: List<String>) {
    if (ids.isEmpty()) return
    viewModelScope.launch {
      repository.moveToTrash(ids)
      selectedMediaIds.value = emptySet()
      statusMessage.value = "${ids.size} item(s) moved to Recently Deleted"
    }
  }

  fun restoreFromTrash(ids: List<String>) {
    if (ids.isEmpty()) return
    viewModelScope.launch {
      repository.restoreFromTrash(ids)
      statusMessage.value = "${ids.size} item(s) restored to Gallery"
    }
  }

  fun deletePermanently(ids: List<String>) {
    if (ids.isEmpty()) return
    viewModelScope.launch {
      repository.deletePermanently(ids)
      statusMessage.value = "${ids.size} item(s) permanently deleted"
    }
  }

  fun emptyTrash() {
    viewModelScope.launch {
      repository.emptyTrash()
      statusMessage.value = "Recently Deleted emptied"
    }
  }

  fun moveToVault(ids: List<String>, inVault: Boolean) {
    if (ids.isEmpty()) return
    viewModelScope.launch {
      repository.moveToVault(ids, inVault)
      selectedMediaIds.value = emptySet()
      statusMessage.value =
        if (inVault) "${ids.size} item(s) locked in Private Vault"
        else "${ids.size} item(s) returned to Gallery"
    }
  }

  fun savePhotoEdits(mediaId: String, edits: PhotoEdits) {
    viewModelScope.launch {
      repository.saveEdits(mediaId, edits)
      statusMessage.value = "Saved non-destructive adjustments"
    }
  }

  fun createAlbum(title: String, description: String, mediaIds: List<String>) {
    viewModelScope.launch {
      val album = repository.createAlbum(title, description, mediaIds)
      statusMessage.value = "Created album \"${album.title}\""
    }
  }

  fun addSelectedToAlbum(albumId: String) {
    val ids = selectedMediaIds.value.toList()
    if (ids.isEmpty()) return
    viewModelScope.launch {
      repository.addMediaToAlbum(albumId, ids)
      selectedMediaIds.value = emptySet()
      statusMessage.value = "Added ${ids.size} item(s) to album"
    }
  }

  fun importPickedMedia(uris: List<Uri>) {
    if (uris.isEmpty()) return
    viewModelScope.launch {
      val count = repository.importPickedUris(uris)
      statusMessage.value =
        if (count > 0) "Imported $count item(s) into MOMENT"
        else "Could not import selected media"
    }
  }

  fun registerCapturedPhoto(file: File) {
    viewModelScope.launch {
      repository.registerCapturedPhoto(file)
      statusMessage.value = "Captured photo added to Today"
    }
  }

  fun updateSearchQuery(query: String) {
    searchQuery.value = query
  }

  fun submitSearchQuery(query: String) {
    searchQuery.value = query
    viewModelScope.launch { repository.addSearchQuery(query) }
  }

  fun clearSearchHistory() {
    viewModelScope.launch { repository.clearSearchHistory() }
  }

  fun setSearchFilterType(type: String) {
    searchFilterType.value = type
  }

  fun recordRecentlyViewed(mediaId: String) {
    viewModelScope.launch { repository.recordRecentlyViewed(mediaId) }
  }

  fun verifyVaultPin(pin: String): Boolean {
    return sha256(pin) == uiState.value.settings.vaultPinHash
  }

  fun saveVaultPin(pin: String, biometricEnabled: Boolean) {
    viewModelScope.launch {
      repository.setVaultPin(pin, biometricEnabled)
      statusMessage.value = "Private Vault PIN saved"
    }
  }

  fun setThemeMode(mode: ThemeMode) {
    viewModelScope.launch { repository.setThemeMode(mode) }
  }

  fun setGridColumns(cols: Int) {
    viewModelScope.launch { repository.setGridColumns(cols) }
  }

  fun setDynamicColor(enabled: Boolean) {
    viewModelScope.launch { repository.setDynamicColor(enabled) }
  }

  fun setAnimationsEnabled(enabled: Boolean) {
    viewModelScope.launch { repository.setAnimationsEnabled(enabled) }
  }

  fun setSortOrder(order: SortOrder) {
    viewModelScope.launch { repository.setSortOrder(order) }
  }

  fun setAutoPlayMuted(enabled: Boolean) {
    viewModelScope.launch { repository.setAutoPlayMuted(enabled) }
  }

  fun setShowHiddenMedia(enabled: Boolean) {
    viewModelScope.launch { repository.setShowHiddenMedia(enabled) }
  }

  fun setAutoAlbumGrouping(enabled: Boolean) {
    viewModelScope.launch { repository.setAutoAlbumGrouping(enabled) }
  }

  fun setBiometricEnabled(enabled: Boolean) {
    viewModelScope.launch { repository.setBiometricEnabled(enabled) }
  }

  fun setHideSensitiveAlbums(enabled: Boolean) {
    viewModelScope.launch { repository.setHideSensitiveAlbums(enabled) }
  }

  fun setAutoPurgeDays(days: Int) {
    viewModelScope.launch { repository.setAutoPurgeDays(days) }
  }

  fun completeOnboarding() {
    viewModelScope.launch { repository.setOnboardingCompleted(true) }
  }

  fun clearCache() {
    viewModelScope.launch {
      repository.clearInternalImportCache()
      statusMessage.value = "Thumbnail & temporary cache cleared"
    }
  }

  fun selectEmptyCategory(category: EmptyStateCategory) {
    _selectedEmptyCategory.value = category
  }

  fun setSelectedAlbumFilter(albumId: String?) {
    _selectedAlbumFilterId.value = albumId
  }
}
