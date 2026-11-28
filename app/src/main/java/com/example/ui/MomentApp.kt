package com.example.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.example.data.model.EmptyStateCategory
import com.example.data.model.HomeFilterChip
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.data.model.ThemeMode
import com.example.ui.components.MainNavTab
import com.example.ui.components.MomentFloatingBottomBar
import com.example.ui.components.MomentNavigationRail
import com.example.ui.screens.AlbumsScreen
import com.example.ui.screens.CreateAlbumScreen
import com.example.ui.screens.CreateVaultPinScreen
import com.example.ui.screens.EmptyStatesScreen
import com.example.ui.screens.ExploreScreen
import com.example.ui.screens.HomeScreen
import com.example.ui.screens.OnboardingScreen
import com.example.ui.screens.PhotoEditorScreen
import com.example.ui.screens.PhotoViewerScreen
import com.example.ui.screens.PrivateVaultLockScreen
import com.example.ui.screens.RecentlyDeletedScreen
import com.example.ui.screens.SearchScreen
import com.example.ui.screens.SettingsScreen
import com.example.ui.screens.VideoPlayerScreen
import com.example.ui.theme.MomentTheme
import kotlinx.coroutines.launch

object MomentRoutes {
  const val HOME = "home"
  const val ALBUMS = "albums"
  const val EXPLORE = "explore"
  const val EXPLORE_FAVORITES = "explore_favorites"
  const val SEARCH = "search"
  const val SETTINGS = "settings"
  const val CREATE_ALBUM = "create_album"
  const val PRIVATE_VAULT = "private_vault"
  const val CREATE_VAULT_PIN = "create_vault_pin"
  const val RECENTLY_DELETED = "recently_deleted"
  const val ONBOARDING = "onboarding"
  const val EMPTY_STATES = "empty_states"
  const val PHOTO_VIEWER = "photo_viewer/{mediaId}?albumId={albumId}"
  const val PHOTO_EDITOR = "photo_editor/{mediaId}"
  const val VIDEO_PLAYER = "video_player/{mediaId}"

  fun photoViewer(mediaId: String, albumId: String? = null): String =
    if (albumId != null) "photo_viewer/$mediaId?albumId=$albumId" else "photo_viewer/$mediaId"

  fun photoEditor(mediaId: String): String = "photo_editor/$mediaId"

  fun videoPlayer(mediaId: String): String = "video_player/$mediaId"
}

@Composable
fun MomentApp(viewModel: MomentViewModel) {
  val uiState by viewModel.uiState.collectAsStateWithLifecycle()
  val emptyCategory by viewModel.selectedEmptyCategory.collectAsStateWithLifecycle()
  val navController = rememberNavController()
  val navBackStackEntry by navController.currentBackStackEntryAsState()
  val currentRoute = navBackStackEntry?.destination?.route ?: MomentRoutes.HOME
  val snackbarHostState = remember { SnackbarHostState() }
  val scope = rememberCoroutineScope()

  LaunchedEffect(uiState.statusMessage) {
    val msg = uiState.statusMessage
    if (!msg.isNullOrBlank()) {
      snackbarHostState.showSnackbar(msg)
      viewModel.clearStatusMessage()
    }
  }

  val toggleTheme = {
    val next =
      if (uiState.settings.themeMode == ThemeMode.DARK) ThemeMode.LIGHT
      else ThemeMode.DARK
    viewModel.setThemeMode(next)
  }

  val openMedia: (MediaItem) -> Unit = { item ->
    if (item.mediaType == MediaType.VIDEO) {
      navController.navigate(MomentRoutes.videoPlayer(item.id))
    } else {
      navController.navigate(MomentRoutes.photoViewer(item.id))
    }
  }

  val topLevelTab: MainNavTab? =
    when (currentRoute) {
      MomentRoutes.HOME -> MainNavTab.PHOTOS
      MomentRoutes.ALBUMS -> MainNavTab.ALBUMS
      MomentRoutes.EXPLORE, MomentRoutes.EXPLORE_FAVORITES -> MainNavTab.EXPLORE
      MomentRoutes.SEARCH -> MainNavTab.SEARCH
      else -> null
    }

  val navigateToTab: (MainNavTab) -> Unit = { tab ->
    val target =
      when (tab) {
        MainNavTab.PHOTOS -> MomentRoutes.HOME
        MainNavTab.ALBUMS -> MomentRoutes.ALBUMS
        MainNavTab.EXPLORE -> MomentRoutes.EXPLORE
        MainNavTab.SEARCH -> MomentRoutes.SEARCH
      }
    navController.navigate(target) {
      popUpTo(MomentRoutes.HOME) { saveState = true }
      launchSingleTop = true
      restoreState = true
    }
  }

  MomentTheme(
    themeMode = uiState.settings.themeMode,
    dynamicColor = uiState.settings.dynamicColor,
  ) {
    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
      val useRail = maxWidth >= 600.dp && topLevelTab != null

      Scaffold(
        snackbarHost = {
          SnackbarHost(
            hostState = snackbarHostState,
            modifier = Modifier.padding(bottom = if (topLevelTab != null && !useRail) 84.dp else 12.dp),
          )
        },
      ) { innerPadding ->
        Row(modifier = Modifier.fillMaxSize()) {
          if (useRail && topLevelTab != null) {
            MomentNavigationRail(
              selectedTab = topLevelTab,
              onSelectTab = navigateToTab,
              modifier = Modifier.fillMaxHeight(),
            )
          }

          Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
            NavHost(
              navController = navController,
              startDestination = MomentRoutes.HOME,
              modifier = Modifier.fillMaxSize(),
            ) {
              composable(MomentRoutes.HOME) {
                HomeScreen(
                  uiState = uiState,
                  onFilterSelect = viewModel::setHomeFilter,
                  onMediaClick = openMedia,
                  onToggleSelection = viewModel::toggleSelection,
                  onClearSelection = viewModel::clearSelection,
                  onToggleFavorite = viewModel::toggleFavorite,
                  onFavoriteSelected = viewModel::favoriteSelected,
                  onMoveSelectedToTrash = {
                    viewModel.moveToTrash(uiState.selectedMediaIds.toList())
                  },
                  onMoveSelectedToVault = {
                    viewModel.moveToVault(uiState.selectedMediaIds.toList(), inVault = true)
                  },
                  onAddSelectedToAlbum = viewModel::addSelectedToAlbum,
                  onCycleGridDensity = {
                    val next =
                      when (uiState.settings.gridColumns) {
                        2 -> 3
                        3 -> 4
                        else -> 2
                      }
                    viewModel.setGridColumns(next)
                  },
                  onImportPickedUris = viewModel::importPickedMedia,
                  onCapturedPhoto = viewModel::registerCapturedPhoto,
                  onToggleThemeMode = toggleTheme,
                  onOpenSearch = { navController.navigate(MomentRoutes.SEARCH) },
                  onOpenSettings = { navController.navigate(MomentRoutes.SETTINGS) },
                  onOpenCreateAlbum = { navController.navigate(MomentRoutes.CREATE_ALBUM) },
                  contentPadding = innerPadding,
                )
              }

              composable(MomentRoutes.ALBUMS) {
                AlbumsScreen(
                  uiState = uiState,
                  onAlbumClick = { album ->
                    scope.launch {
                      val ids = viewModel.repository.getAlbumMediaIds(album.id)
                      val leadId =
                        album.coverMediaId
                          ?: ids.firstOrNull()
                          ?: uiState.galleryMedia.firstOrNull()?.id
                      if (leadId != null) {
                        navController.navigate(MomentRoutes.photoViewer(leadId, album.id))
                      } else {
                        viewModel.selectEmptyCategory(EmptyStateCategory.ALBUMS)
                        navController.navigate(MomentRoutes.EMPTY_STATES)
                      }
                    }
                  },
                  onCreateAlbumClick = { navController.navigate(MomentRoutes.CREATE_ALBUM) },
                  onSmartCategoryClick = { chip ->
                    viewModel.setHomeFilter(chip)
                    navigateToTab(MainNavTab.PHOTOS)
                  },
                  onOpenVaultClick = { navController.navigate(MomentRoutes.PRIVATE_VAULT) },
                  onOpenSearch = { navController.navigate(MomentRoutes.SEARCH) },
                  onOpenSettings = { navController.navigate(MomentRoutes.SETTINGS) },
                  onToggleThemeMode = toggleTheme,
                  contentPadding = innerPadding,
                )
              }

              composable(MomentRoutes.EXPLORE) {
                ExploreScreen(
                  uiState = uiState,
                  favoritesOnlyMode = false,
                  onOpenFavoritesFocus = { navController.navigate(MomentRoutes.EXPLORE_FAVORITES) },
                  onMediaClick = openMedia,
                  onOpenVideoHighlight = { video ->
                    if (video != null) navController.navigate(MomentRoutes.videoPlayer(video.id))
                    else {
                      viewModel.selectEmptyCategory(EmptyStateCategory.GALLERY)
                      navController.navigate(MomentRoutes.EMPTY_STATES)
                    }
                  },
                  onSearchTag = { query ->
                    viewModel.submitSearchQuery(query)
                    navController.navigate(MomentRoutes.SEARCH)
                  },
                  onOpenVault = { navController.navigate(MomentRoutes.PRIVATE_VAULT) },
                  onOpenTrash = { navController.navigate(MomentRoutes.RECENTLY_DELETED) },
                  onOpenEmptyShowcase = { category ->
                    viewModel.selectEmptyCategory(category)
                    navController.navigate(MomentRoutes.EMPTY_STATES)
                  },
                  onOpenSearch = { navController.navigate(MomentRoutes.SEARCH) },
                  onOpenSettings = { navController.navigate(MomentRoutes.SETTINGS) },
                  onToggleThemeMode = toggleTheme,
                  contentPadding = innerPadding,
                )
              }

              composable(MomentRoutes.EXPLORE_FAVORITES) {
                ExploreScreen(
                  uiState = uiState,
                  favoritesOnlyMode = true,
                  onBackFromFavorites = { navController.popBackStack() },
                  onOpenFavoritesFocus = {},
                  onMediaClick = openMedia,
                  onOpenVideoHighlight = {},
                  onSearchTag = {},
                  onOpenVault = {},
                  onOpenTrash = {},
                  onOpenEmptyShowcase = {},
                  onOpenSearch = { navController.navigate(MomentRoutes.SEARCH) },
                  onOpenSettings = { navController.navigate(MomentRoutes.SETTINGS) },
                  onToggleThemeMode = toggleTheme,
                  contentPadding = innerPadding,
                )
              }

              composable(MomentRoutes.SEARCH) {
                SearchScreen(
                  uiState = uiState,
                  onBack = {
                    if (!navController.popBackStack()) navigateToTab(MainNavTab.PHOTOS)
                  },
                  onQueryChange = viewModel::updateSearchQuery,
                  onQuerySubmit = viewModel::submitSearchQuery,
                  onClearHistory = viewModel::clearSearchHistory,
                  onFilterTypeSelect = viewModel::setSearchFilterType,
                  onMediaClick = openMedia,
                  onToggleThemeMode = toggleTheme,
                  contentPadding = innerPadding,
                )
              }

              composable(MomentRoutes.SETTINGS) {
                SettingsScreen(
                  uiState = uiState,
                  onBack = { navController.popBackStack() },
                  onThemeModeSelect = viewModel::setThemeMode,
                  onGridColumnsSelect = viewModel::setGridColumns,
                  onDynamicColorToggle = viewModel::setDynamicColor,
                  onAnimationsToggle = viewModel::setAnimationsEnabled,
                  onSortOrderSelect = viewModel::setSortOrder,
                  onAutoPlayMutedToggle = viewModel::setAutoPlayMuted,
                  onAutoAlbumGroupingToggle = viewModel::setAutoAlbumGrouping,
                  onOpenVault = { navController.navigate(MomentRoutes.PRIVATE_VAULT) },
                  onOpenCreatePin = { navController.navigate(MomentRoutes.CREATE_VAULT_PIN) },
                  onOpenTrash = { navController.navigate(MomentRoutes.RECENTLY_DELETED) },
                  onOpenOnboarding = { navController.navigate(MomentRoutes.ONBOARDING) },
                  onOpenEmptyShowcase = {
                    viewModel.selectEmptyCategory(EmptyStateCategory.GALLERY)
                    navController.navigate(MomentRoutes.EMPTY_STATES)
                  },
                  onCleanCache = viewModel::clearCache,
                )
              }

              composable(MomentRoutes.CREATE_ALBUM) {
                CreateAlbumScreen(
                  availableMedia = uiState.galleryMedia,
                  onBack = { navController.popBackStack() },
                  onCreateAlbum = { title, desc, ids ->
                    viewModel.createAlbum(title, desc, ids)
                    navController.popBackStack()
                  },
                )
              }

              composable(MomentRoutes.PRIVATE_VAULT) {
                PrivateVaultLockScreen(
                  vaultMedia = uiState.vaultMedia,
                  biometricEnabled = uiState.settings.biometricEnabled,
                  isCustomPinConfigured = uiState.settings.isCustomPinConfigured,
                  verifyPin = viewModel::verifyVaultPin,
                  onBack = { navController.popBackStack() },
                  onUnlockedEmptyVault = {
                    viewModel.selectEmptyCategory(EmptyStateCategory.PRIVATE_VAULT)
                    navController.navigate(MomentRoutes.EMPTY_STATES)
                  },
                  onForgotPin = { navController.navigate(MomentRoutes.CREATE_VAULT_PIN) },
                  onRestoreFromVault = { mediaId ->
                    viewModel.moveToVault(listOf(mediaId), inVault = false)
                  },
                  onMediaClick = openMedia,
                )
              }

              composable(MomentRoutes.CREATE_VAULT_PIN) {
                CreateVaultPinScreen(
                  initialBiometricEnabled = uiState.settings.biometricEnabled,
                  onBack = { navController.popBackStack() },
                  onPinSaved = { pin, bio ->
                    viewModel.saveVaultPin(pin, bio)
                    navController.popBackStack()
                  },
                )
              }

              composable(MomentRoutes.RECENTLY_DELETED) {
                RecentlyDeletedScreen(
                  deletedMedia = uiState.deletedMedia,
                  autoPurgeDays = uiState.settings.autoPurgeDays,
                  onAutoPurgeDaysChange = viewModel::setAutoPurgeDays,
                  onBack = { navController.popBackStack() },
                  onRestoreIds = { ids ->
                    viewModel.restoreFromTrash(ids)
                    navigateToTab(MainNavTab.PHOTOS)
                  },
                  onDeleteForeverIds = viewModel::deletePermanently,
                  onEmptyTrash = viewModel::emptyTrash,
                )
              }

              composable(MomentRoutes.ONBOARDING) {
                OnboardingScreen(
                  photoCount = uiState.galleryMedia.count { it.mediaType == MediaType.PHOTO },
                  videoCount = uiState.galleryMedia.count { it.mediaType == MediaType.VIDEO },
                  albumCount = uiState.albums.size,
                  onImportPickedUris = viewModel::importPickedMedia,
                  onContinueToGallery = {
                    viewModel.completeOnboarding()
                    navigateToTab(MainNavTab.PHOTOS)
                  },
                )
              }

              composable(MomentRoutes.EMPTY_STATES) {
                EmptyStatesScreen(
                  selectedCategory = emptyCategory,
                  onSelectCategory = viewModel::selectEmptyCategory,
                  onBack = { navController.popBackStack() },
                  onBrowseCameraRoll = {
                    viewModel.setHomeFilter(HomeFilterChip.ALL)
                    navigateToTab(MainNavTab.PHOTOS)
                  },
                  onCreateAlbum = { navController.navigate(MomentRoutes.CREATE_ALBUM) },
                )
              }

              composable(
                route = MomentRoutes.PHOTO_VIEWER,
                arguments =
                  listOf(
                    navArgument("mediaId") { type = NavType.StringType },
                    navArgument("albumId") {
                      type = NavType.StringType
                      nullable = true
                      defaultValue = null
                    },
                  ),
              ) { entry ->
                val mediaId = entry.arguments?.getString("mediaId") ?: ""
                val albumId = entry.arguments?.getString("albumId")
                var albumMediaIds by remember(albumId) { mutableStateOf<List<String>?>(null) }

                LaunchedEffect(albumId) {
                  albumMediaIds =
                    if (albumId != null) viewModel.repository.getAlbumMediaIds(albumId) else null
                }

                val mediaPool =
                  remember(uiState.galleryMedia, uiState.vaultMedia, albumMediaIds, mediaId) {
                    val allActive = uiState.galleryMedia + uiState.vaultMedia
                    val ids = albumMediaIds
                    if (!ids.isNullOrEmpty()) {
                      val filtered = allActive.filter { it.id in ids }
                      filtered.ifEmpty { allActive }
                    } else {
                      allActive
                    }
                  }

                PhotoViewerScreen(
                  mediaList = mediaPool,
                  initialMediaId = mediaId,
                  onBack = { navController.popBackStack() },
                  onEditClick = { item -> navController.navigate(MomentRoutes.photoEditor(item.id)) },
                  onVideoClick = { item -> navController.navigate(MomentRoutes.videoPlayer(item.id)) },
                  onToggleFavorite = viewModel::toggleFavorite,
                  onMoveToVault = { item ->
                    viewModel.moveToVault(listOf(item.id), inVault = true)
                  },
                  onDeleteToTrash = { item ->
                    viewModel.moveToTrash(listOf(item.id))
                  },
                  onMediaViewed = viewModel::recordRecentlyViewed,
                )
              }

              composable(
                route = MomentRoutes.PHOTO_EDITOR,
                arguments = listOf(navArgument("mediaId") { type = NavType.StringType }),
              ) { entry ->
                val mediaId = entry.arguments?.getString("mediaId") ?: ""
                val mediaItem =
                  (uiState.galleryMedia + uiState.vaultMedia).firstOrNull { it.id == mediaId }
                    ?: uiState.galleryMedia.firstOrNull()
                if (mediaItem != null) {
                  PhotoEditorScreen(
                    mediaItem = mediaItem,
                    onDiscard = { navController.popBackStack() },
                    onSave = { edits ->
                      viewModel.savePhotoEdits(mediaItem.id, edits)
                      navController.popBackStack()
                    },
                  )
                }
              }

              composable(
                route = MomentRoutes.VIDEO_PLAYER,
                arguments = listOf(navArgument("mediaId") { type = NavType.StringType }),
              ) { entry ->
                val mediaId = entry.arguments?.getString("mediaId") ?: ""
                val mediaItem =
                  (uiState.galleryMedia + uiState.vaultMedia).firstOrNull { it.id == mediaId }
                    ?: uiState.videoMedia.firstOrNull()
                    ?: uiState.galleryMedia.firstOrNull()
                if (mediaItem != null) {
                  VideoPlayerScreen(
                    mediaItem = mediaItem,
                    initialMuted = uiState.settings.autoPlayMuted,
                    onBack = { navController.popBackStack() },
                    onMediaViewed = viewModel::recordRecentlyViewed,
                  )
                }
              }
            }

            if (topLevelTab != null && !useRail) {
              MomentFloatingBottomBar(
                selectedTab = topLevelTab,
                onSelectTab = navigateToTab,
                modifier = Modifier.align(Alignment.BottomCenter),
              )
            }
          }
        }
      }
    }
  }
}
