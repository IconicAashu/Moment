package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.outlined.AutoAwesome
import androidx.compose.material.icons.outlined.DeleteOutline
import androidx.compose.material.icons.outlined.Hd
import androidx.compose.material.icons.outlined.History
import androidx.compose.material.icons.outlined.LocationOn
import androidx.compose.material.icons.outlined.Videocam
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.model.EmptyStateCategory
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.ui.MomentUiState
import com.example.ui.components.MomentBrandTopBar
import com.example.ui.components.MomentMediaImage

@Composable
fun ExploreScreen(
  uiState: MomentUiState,
  favoritesOnlyMode: Boolean = false,
  onBackFromFavorites: () -> Unit = {},
  onOpenFavoritesFocus: () -> Unit,
  onMediaClick: (MediaItem) -> Unit,
  onOpenVideoHighlight: (MediaItem?) -> Unit,
  onSearchTag: (String) -> Unit,
  onOpenVault: () -> Unit,
  onOpenTrash: () -> Unit,
  onOpenEmptyShowcase: (EmptyStateCategory) -> Unit,
  onOpenSearch: () -> Unit,
  onOpenSettings: () -> Unit,
  onToggleThemeMode: () -> Unit,
  contentPadding: PaddingValues = PaddingValues(0.dp),
) {
  if (favoritesOnlyMode) {
    BackHandler(onBack = onBackFromFavorites)
    FavoritesExploreDetail(
      favorites = uiState.favoritesMedia,
      onBack = onBackFromFavorites,
      onMediaClick = onMediaClick,
      onBrowseGallery = onBackFromFavorites,
      contentPadding = contentPadding,
    )
    return
  }

  val leadFavorite = uiState.favoritesMedia.firstOrNull() ?: uiState.galleryMedia.firstOrNull()
  val leadVideo = uiState.videoMedia.firstOrNull()

  LazyColumn(
    modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background),
    contentPadding =
      PaddingValues(bottom = contentPadding.calculateBottomPadding() + 110.dp),
  ) {
    item {
      MomentBrandTopBar(
        onSearchClick = onOpenSearch,
        onSettingsClick = onOpenSettings,
        onToggleThemeClick = onToggleThemeMode,
      )
    }

    item {
      Column(modifier = Modifier.padding(horizontal = 20.dp)) {
        Text(
          text = "CURATED DISCOVERY",
          style = MaterialTheme.typography.labelSmall.copy(
            letterSpacing = 1.6.sp,
            fontWeight = FontWeight.Bold,
          ),
          color = MaterialTheme.colorScheme.primary,
        )
        Text(
          text = "Explore",
          style = MaterialTheme.typography.displayMedium.copy(fontWeight = FontWeight.ExtraBold),
          color = MaterialTheme.colorScheme.onSurface,
        )
        Spacer(modifier = Modifier.height(16.dp))
      }
    }

    // Favorites Bento Hero Card
    item {
      Box(
        modifier =
          Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp)
            .height(210.dp)
            .clip(RoundedCornerShape(24.dp))
            .background(MaterialTheme.colorScheme.surfaceContainerHigh)
            .clickable(onClick = onOpenFavoritesFocus)
            .testTag("explore_favorites_hero"),
      ) {
        if (leadFavorite != null) {
          MomentMediaImage(
            item = leadFavorite,
            contentDescription = "Favorites collection",
            contentScale = ContentScale.Crop,
            modifier = Modifier.fillMaxSize(),
          )
        }
        Box(
          modifier =
            Modifier
              .fillMaxSize()
              .background(
                Brush.verticalGradient(
                  listOf(Color.Black.copy(alpha = 0.1f), Color.Black.copy(alpha = 0.72f))
                )
              )
        )
        Surface(
          shape = CircleShape,
          color = Color.White.copy(alpha = 0.18f),
          modifier = Modifier.align(Alignment.TopEnd).padding(16.dp).size(40.dp),
        ) {
          Box(contentAlignment = Alignment.Center) {
            Icon(
              imageVector = Icons.Filled.Favorite,
              contentDescription = null,
              tint = Color(0xFFFF7A59),
              modifier = Modifier.size(20.dp),
            )
          }
        }
        Column(modifier = Modifier.align(Alignment.BottomStart).padding(18.dp)) {
          Text(
            text = "${uiState.favoritesMedia.size} CURATED MOMENTS",
            style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.2.sp),
            color = Color.White.copy(alpha = 0.8f),
          )
          Spacer(modifier = Modifier.height(2.dp))
          Text(
            text = "Favorites",
            style = MaterialTheme.typography.headlineLarge.copy(fontWeight = FontWeight.Bold),
            color = Color.White,
          )
        }
      }
      Spacer(modifier = Modifier.height(22.dp))
    }

    // Curated Places & Highlights
    item {
      Column(modifier = Modifier.padding(horizontal = 20.dp)) {
        Text(
          text = "Highlights & Places",
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
        )
        Spacer(modifier = Modifier.height(12.dp))
      }
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .horizontalScroll(rememberScrollState())
            .padding(horizontal = 20.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
      ) {
        val highlightStories =
          listOf(
            Triple("Kyoto Dusk", "Gion & Fushimi", uiState.galleryMedia.firstOrNull { it.id == "m_torii_sunset" }),
            Triple("Arashiyama", "Bamboo Canopy", uiState.galleryMedia.firstOrNull { it.id == "m_bamboo_wind" }),
            Triple("Uji Atelier", "Matcha & Craft", uiState.galleryMedia.firstOrNull { it.id == "m_matcha_still" }),
          )
        highlightStories.forEach { (title, sub, item) ->
          Box(
            modifier =
              Modifier
                .width(156.dp)
                .height(196.dp)
                .clip(RoundedCornerShape(20.dp))
                .background(MaterialTheme.colorScheme.surfaceContainerHigh)
                .clickable {
                  if (item != null) onMediaClick(item) else onSearchTag(title)
                }
                .testTag("explore_story_${title.lowercase().replace(" ", "_")}"),
          ) {
            if (item != null) {
              MomentMediaImage(
                item = item,
                contentDescription = title,
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize(),
              )
            }
            Box(
              modifier =
                Modifier
                  .fillMaxSize()
                  .background(
                    Brush.verticalGradient(
                      listOf(Color.Transparent, Color.Black.copy(alpha = 0.72f))
                    )
                  )
            )
            Column(modifier = Modifier.align(Alignment.BottomStart).padding(12.dp)) {
              Text(
                text = title,
                style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold),
                color = Color.White,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
              )
              Text(
                text = sub,
                style = MaterialTheme.typography.labelSmall,
                color = Color.White.copy(alpha = 0.78f),
              )
            }
          }
        }
      }
      Spacer(modifier = Modifier.height(24.dp))
    }

    // Categories Grid
    item {
      Column(modifier = Modifier.padding(horizontal = 20.dp)) {
        Text(
          text = "Categories",
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
        )
        Spacer(modifier = Modifier.height(12.dp))
        Row(
          modifier = Modifier.fillMaxWidth(),
          horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
          ExploreCategoryTile(
            icon = Icons.Outlined.Videocam,
            title = "Videos",
            subtitle = "${uiState.videoMedia.size} clips",
            onClick = { onOpenVideoHighlight(leadVideo) },
            modifier = Modifier.weight(1f),
            testTag = "explore_category_videos",
          )
          ExploreCategoryTile(
            icon = Icons.Outlined.Hd,
            title = "RAW Negatives",
            subtitle = "${uiState.galleryMedia.count { it.isRaw }} DNG files",
            onClick = { onSearchTag("RAW") },
            modifier = Modifier.weight(1f),
            testTag = "explore_category_raw",
          )
        }
        Spacer(modifier = Modifier.height(12.dp))
        Row(
          modifier = Modifier.fillMaxWidth(),
          horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
          ExploreCategoryTile(
            icon = Icons.Outlined.LocationOn,
            title = "Kyoto, Japan",
            subtitle = "On-device geo tags",
            onClick = { onSearchTag("Kyoto") },
            modifier = Modifier.weight(1f),
            testTag = "explore_category_kyoto",
          )
          ExploreCategoryTile(
            icon = Icons.Outlined.History,
            title = "Recently Viewed",
            subtitle = "${uiState.recentlyViewedMedia.size} recent",
            onClick = {
              val first = uiState.recentlyViewedMedia.firstOrNull()
              if (first != null) onMediaClick(first)
              else onOpenEmptyShowcase(EmptyStateCategory.RECENTLY_VIEWED)
            },
            modifier = Modifier.weight(1f),
            testTag = "explore_category_recent",
          )
        }
        Spacer(modifier = Modifier.height(24.dp))
      }
    }

    // Utilities Section (Hidden Vault, Recently Deleted, Empty States Showcase)
    item {
      Column(modifier = Modifier.padding(horizontal = 20.dp)) {
        Text(
          text = "Utilities",
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
        )
        Spacer(modifier = Modifier.height(12.dp))

        UtilityRowCard(
          icon = Icons.Filled.Lock,
          title = "Hidden Vault",
          subtitle =
            if (uiState.vaultMedia.isEmpty()) "PIN & biometric protected folder"
            else "${uiState.vaultMedia.size} encrypted moments",
          badgeText = "Locked",
          onClick = onOpenVault,
          testTag = "explore_hidden_vault",
        )
        Spacer(modifier = Modifier.height(10.dp))
        UtilityRowCard(
          icon = Icons.Outlined.DeleteOutline,
          title = "Recently Deleted",
          subtitle = "Items retained for ${uiState.settings.autoPurgeDays} days",
          badgeText = if (uiState.deletedMedia.isNotEmpty()) "${uiState.deletedMedia.size}" else null,
          onClick = onOpenTrash,
          testTag = "explore_recently_deleted",
        )
        Spacer(modifier = Modifier.height(10.dp))
        UtilityRowCard(
          icon = Icons.Outlined.AutoAwesome,
          title = "Empty States Showcase",
          subtitle = "Inspect editorial illustrations for all empty views",
          badgeText = null,
          onClick = { onOpenEmptyShowcase(EmptyStateCategory.GALLERY) },
          testTag = "explore_empty_states",
        )
      }
    }
  }
}

@Composable
private fun FavoritesExploreDetail(
  favorites: List<MediaItem>,
  onBack: () -> Unit,
  onMediaClick: (MediaItem) -> Unit,
  onBrowseGallery: () -> Unit,
  contentPadding: PaddingValues,
) {
  LazyColumn(
    modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background),
    contentPadding = PaddingValues(bottom = contentPadding.calculateBottomPadding() + 90.dp),
  ) {
    item {
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .padding(top = 44.dp, bottom = 14.dp, start = 16.dp, end = 20.dp),
        verticalAlignment = Alignment.CenterVertically,
      ) {
        IconButton(
          onClick = onBack,
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(MaterialTheme.colorScheme.surfaceContainerHigh)
              .testTag("favorites_back_button"),
        ) {
          Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Go back")
        }
        Spacer(modifier = Modifier.width(12.dp))
        Column {
          Text(
            text = "Favorites",
            style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold),
          )
          Text(
            text = "${favorites.size} starred moments",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
          )
        }
      }
    }

    if (favorites.isEmpty()) {
      item {
        Column(
          modifier = Modifier.fillMaxWidth().padding(32.dp),
          horizontalAlignment = Alignment.CenterHorizontally,
        ) {
          Icon(
            imageVector = Icons.Filled.Favorite,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(48.dp),
          )
          Spacer(modifier = Modifier.height(12.dp))
          Text("No favorites yet", style = MaterialTheme.typography.titleMedium)
          Spacer(modifier = Modifier.height(12.dp))
          Surface(
            onClick = onBrowseGallery,
            shape = RoundedCornerShape(9999.dp),
            color = MaterialTheme.colorScheme.primary,
          ) {
            Text(
              text = "Browse Gallery",
              color = MaterialTheme.colorScheme.onPrimary,
              modifier = Modifier.padding(horizontal = 20.dp, vertical = 12.dp),
            )
          }
        }
      }
    } else {
      val rows = favorites.chunked(2)
      items(rows.size) { rowIndex ->
        val row = rows[rowIndex]
        Row(
          modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
          horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
          row.forEach { item ->
            Box(
              modifier =
                Modifier
                  .weight(1f)
                  .aspectRatio(0.9f)
                  .clip(RoundedCornerShape(18.dp))
                  .clickable { onMediaClick(item) },
            ) {
              MomentMediaImage(
                item = item,
                contentDescription = item.title,
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize(),
              )
              if (item.mediaType == MediaType.VIDEO) {
                Icon(
                  imageVector = Icons.Filled.PlayArrow,
                  contentDescription = null,
                  tint = Color.White,
                  modifier = Modifier.align(Alignment.BottomEnd).padding(10.dp).size(20.dp),
                )
              }
              Icon(
                imageVector = Icons.Filled.Favorite,
                contentDescription = null,
                tint = Color(0xFFFF7A59),
                modifier = Modifier.align(Alignment.TopEnd).padding(10.dp).size(18.dp),
              )
            }
          }
          if (row.size == 1) Spacer(modifier = Modifier.weight(1f))
        }
      }
    }
  }
}

@Composable
private fun ExploreCategoryTile(
  icon: ImageVector,
  title: String,
  subtitle: String,
  onClick: () -> Unit,
  modifier: Modifier = Modifier,
  testTag: String,
) {
  Surface(
    onClick = onClick,
    shape = RoundedCornerShape(18.dp),
    color = MaterialTheme.colorScheme.surfaceContainerLow,
    modifier = modifier.testTag(testTag),
  ) {
    Column(modifier = Modifier.padding(16.dp)) {
      Box(
        modifier =
          Modifier
            .size(38.dp)
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.14f)),
        contentAlignment = Alignment.Center,
      ) {
        Icon(
          imageVector = icon,
          contentDescription = null,
          tint = MaterialTheme.colorScheme.primary,
          modifier = Modifier.size(20.dp),
        )
      }
      Spacer(modifier = Modifier.height(12.dp))
      Text(
        text = title,
        style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold),
        color = MaterialTheme.colorScheme.onSurface,
      )
      Text(
        text = subtitle,
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
      )
    }
  }
}

@Composable
private fun UtilityRowCard(
  icon: ImageVector,
  title: String,
  subtitle: String,
  badgeText: String?,
  onClick: () -> Unit,
  testTag: String,
) {
  Surface(
    onClick = onClick,
    shape = RoundedCornerShape(18.dp),
    color = MaterialTheme.colorScheme.surfaceContainerLow,
    modifier = Modifier.fillMaxWidth().testTag(testTag),
  ) {
    Row(
      modifier = Modifier.padding(16.dp),
      verticalAlignment = Alignment.CenterVertically,
      horizontalArrangement = Arrangement.SpaceBetween,
    ) {
      Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier.weight(1f),
      ) {
        Box(
          modifier =
            Modifier
              .size(42.dp)
              .clip(CircleShape)
              .background(MaterialTheme.colorScheme.surfaceContainerHigh),
          contentAlignment = Alignment.Center,
        ) {
          Icon(
            imageVector = icon,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(20.dp),
          )
        }
        Spacer(modifier = Modifier.width(14.dp))
        Column {
          Text(
            text = title,
            style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold),
            color = MaterialTheme.colorScheme.onSurface,
          )
          Text(
            text = subtitle,
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
          )
        }
      }

      Row(verticalAlignment = Alignment.CenterVertically) {
        if (badgeText != null) {
          Surface(
            shape = RoundedCornerShape(9999.dp),
            color = MaterialTheme.colorScheme.primary.copy(alpha = 0.14f),
          ) {
            Text(
              text = badgeText,
              style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
              color = MaterialTheme.colorScheme.primary,
              modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
            )
          }
          Spacer(modifier = Modifier.width(6.dp))
        }
        Icon(
          imageVector = Icons.Filled.ChevronRight,
          contentDescription = null,
          tint = MaterialTheme.colorScheme.onSurfaceVariant,
        )
      }
    }
  }
}
