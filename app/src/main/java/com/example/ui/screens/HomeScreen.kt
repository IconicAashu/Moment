package com.example.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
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
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.outlined.AddAPhoto
import androidx.compose.material.icons.outlined.CreateNewFolder
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.FavoriteBorder
import androidx.compose.material.icons.outlined.GridView
import androidx.compose.material.icons.outlined.PhotoLibrary
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.FileProvider
import com.example.data.model.Album
import com.example.data.model.HomeFilterChip
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.data.model.ThemeMode
import com.example.ui.MomentUiState
import com.example.ui.components.MomentBrandTopBar
import com.example.ui.components.MomentMediaImage
import com.example.ui.theme.LocalIsAmoledDark
import java.io.File

@OptIn(ExperimentalFoundationApi::class, ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
  uiState: MomentUiState,
  onFilterSelect: (HomeFilterChip) -> Unit,
  onMediaClick: (MediaItem) -> Unit,
  onToggleSelection: (String) -> Unit,
  onClearSelection: () -> Unit,
  onToggleFavorite: (MediaItem) -> Unit,
  onFavoriteSelected: () -> Unit,
  onMoveSelectedToTrash: () -> Unit,
  onMoveSelectedToVault: () -> Unit,
  onAddSelectedToAlbum: (String) -> Unit,
  onCycleGridDensity: () -> Unit,
  onImportPickedUris: (List<Uri>) -> Unit,
  onCapturedPhoto: (File) -> Unit,
  onToggleThemeMode: () -> Unit,
  onOpenSearch: () -> Unit,
  onOpenSettings: () -> Unit,
  onOpenCreateAlbum: () -> Unit,
  contentPadding: PaddingValues = PaddingValues(0.dp),
) {
  val context = LocalContext.current
  val isDark = LocalIsAmoledDark.current
  val isSelectionMode = uiState.selectedMediaIds.isNotEmpty()
  var showAlbumPicker by remember { mutableStateOf(false) }
  var pendingCameraFile by remember { mutableStateOf<File?>(null) }

  val photoPickerLauncher =
    rememberLauncherForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(12)) { uris ->
      if (uris.isNotEmpty()) {
        onImportPickedUris(uris)
      }
    }

  val cameraLauncher =
    rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { success ->
      val file = pendingCameraFile
      if (success && file != null && file.exists()) {
        onCapturedPhoto(file)
      }
      pendingCameraFile = null
    }

  val launchImportPicker = {
    photoPickerLauncher.launch(
      PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo)
    )
  }

  val launchCamera = {
    val file = File(context.cacheDir, "moment_cam_${System.currentTimeMillis()}.jpg")
    pendingCameraFile = file
    val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
    cameraLauncher.launch(uri)
  }

  val grouped =
    remember(uiState.filteredHomeMedia) {
      uiState.filteredHomeMedia.groupBy { it.dateGroupLabel }
    }

  Box(modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
    LazyColumn(
      modifier = Modifier.fillMaxSize(),
      contentPadding =
        PaddingValues(
          bottom = contentPadding.calculateBottomPadding() + 110.dp,
        ),
    ) {
      item {
        if (isSelectionMode) {
          SelectionHeaderBar(
            count = uiState.selectedMediaIds.size,
            onClear = onClearSelection,
            onFavorite = onFavoriteSelected,
            onAddToAlbum = { showAlbumPicker = true },
            onMoveToVault = onMoveSelectedToVault,
            onTrash = onMoveSelectedToTrash,
          )
        } else {
          MomentBrandTopBar(
            onSearchClick = onOpenSearch,
            onSettingsClick = onOpenSettings,
            onAddMediaClick = launchImportPicker,
            onToggleThemeClick = onToggleThemeMode,
          )
        }
      }

      item {
        Column(modifier = Modifier.padding(horizontal = 20.dp)) {
          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Bottom,
          ) {
            Column {
              Text(
                text = "CURATED TIMELINE",
                style = MaterialTheme.typography.labelSmall.copy(
                  letterSpacing = 1.6.sp,
                  fontWeight = FontWeight.Bold,
                ),
                color = MaterialTheme.colorScheme.primary,
              )
              Spacer(modifier = Modifier.height(2.dp))
              Text(
                text = "Your Moments",
                style = MaterialTheme.typography.displayMedium.copy(fontWeight = FontWeight.ExtraBold),
                color = MaterialTheme.colorScheme.onSurface,
              )
            }

            FilledTonalButton(
              onClick = onCycleGridDensity,
              shape = RoundedCornerShape(9999.dp),
              contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
              modifier = Modifier.height(36.dp).testTag("home_grid_density_button"),
            ) {
              Icon(
                imageVector = Icons.Outlined.GridView,
                contentDescription = "Grid columns",
                modifier = Modifier.size(16.dp),
              )
              Spacer(modifier = Modifier.width(6.dp))
              Text(
                text = "${uiState.settings.gridColumns}×",
                style = MaterialTheme.typography.labelMedium,
              )
            }
          }

          Spacer(modifier = Modifier.height(14.dp))

          // Filter Chips Row + Quick Camera
          Row(
            modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically,
          ) {
            HomeFilterChip.entries.forEach { chip ->
              val selected = uiState.activeHomeFilter == chip
              FilterChip(
                selected = selected,
                onClick = { onFilterSelect(chip) },
                label = {
                  Text(
                    text = chip.label,
                    style = MaterialTheme.typography.labelMedium.copy(
                      fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                    ),
                  )
                },
                shape = RoundedCornerShape(9999.dp),
                colors =
                  FilterChipDefaults.filterChipColors(
                    selectedContainerColor = MaterialTheme.colorScheme.primary,
                    selectedLabelColor = MaterialTheme.colorScheme.onPrimary,
                    containerColor = MaterialTheme.colorScheme.surfaceContainerLow,
                    labelColor = MaterialTheme.colorScheme.onSurfaceVariant,
                  ),
                border =
                  FilterChipDefaults.filterChipBorder(
                    enabled = true,
                    selected = selected,
                    borderColor = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.4f),
                    selectedBorderColor = Color.Transparent,
                  ),
                modifier = Modifier.testTag("home_filter_${chip.name.lowercase()}"),
              )
            }

            FilterChip(
              selected = false,
              onClick = launchCamera,
              leadingIcon = {
                Icon(
                  imageVector = Icons.Outlined.AddAPhoto,
                  contentDescription = null,
                  modifier = Modifier.size(16.dp),
                )
              },
              label = { Text("Camera", style = MaterialTheme.typography.labelMedium) },
              shape = RoundedCornerShape(9999.dp),
              colors =
                FilterChipDefaults.filterChipColors(
                  containerColor = MaterialTheme.colorScheme.surfaceContainer,
                  labelColor = MaterialTheme.colorScheme.onSurface,
                ),
              modifier = Modifier.testTag("home_camera_chip"),
            )
          }

          Spacer(modifier = Modifier.height(18.dp))
        }
      }

      if (grouped.isEmpty()) {
        item {
          EmptyFilterState(
            filter = uiState.activeHomeFilter,
            onImportClick = launchImportPicker,
            onResetFilter = { onFilterSelect(HomeFilterChip.ALL) },
          )
        }
      } else {
        grouped.forEach { (groupLabel, groupItems) ->
          item(key = "header_$groupLabel") {
            Row(
              modifier =
                Modifier
                  .fillMaxWidth()
                  .padding(horizontal = 20.dp, vertical = 10.dp),
              horizontalArrangement = Arrangement.SpaceBetween,
              verticalAlignment = Alignment.CenterVertically,
            ) {
              Text(
                text = groupLabel,
                style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
                color = MaterialTheme.colorScheme.onSurface,
              )
              Text(
                text = "${groupItems.size} items",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
              )
            }
          }

          if (groupLabel == "Today" && uiState.activeHomeFilter == HomeFilterChip.ALL && groupItems.isNotEmpty()) {
            // Editorial Bento Header: Featured 4:3 card on Today + remaining items in dense grid
            val heroItem = groupItems.first()
            val rest = groupItems.drop(1)
            item(key = "hero_${heroItem.id}") {
              FeaturedHeroMomentCard(
                item = heroItem,
                isSelected = heroItem.id in uiState.selectedMediaIds,
                isSelectionMode = isSelectionMode,
                onClick = {
                  if (isSelectionMode) onToggleSelection(heroItem.id) else onMediaClick(heroItem)
                },
                onLongClick = { onToggleSelection(heroItem.id) },
                onToggleFavorite = { onToggleFavorite(heroItem) },
                modifier = Modifier.padding(horizontal = 20.dp).padding(bottom = 10.dp),
              )
            }
            val cols = uiState.settings.gridColumns
            val rows = rest.chunked(cols)
            items(rows, key = { row -> "row_today_${row.first().id}" }) { rowItems ->
              MediaGridRow(
                items = rowItems,
                columns = cols,
                selectedIds = uiState.selectedMediaIds,
                isSelectionMode = isSelectionMode,
                onMediaClick = onMediaClick,
                onToggleSelection = onToggleSelection,
              )
            }
          } else {
            val cols = uiState.settings.gridColumns
            val rows = groupItems.chunked(cols)
            items(rows, key = { row -> "row_${groupLabel}_${row.first().id}" }) { rowItems ->
              MediaGridRow(
                items = rowItems,
                columns = cols,
                selectedIds = uiState.selectedMediaIds,
                isSelectionMode = isSelectionMode,
                onMediaClick = onMediaClick,
                onToggleSelection = onToggleSelection,
              )
            }
          }

          item(key = "spacer_$groupLabel") {
            Spacer(modifier = Modifier.height(14.dp))
          }
        }
      }
    }

    if (showAlbumPicker) {
      ModalBottomSheet(onDismissRequest = { showAlbumPicker = false }) {
        Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 12.dp)) {
          Text(
            text = "Add to Album",
            style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
          )
          Spacer(modifier = Modifier.height(12.dp))
          uiState.albums.forEach { album ->
            Surface(
              onClick = {
                onAddSelectedToAlbum(album.id)
                showAlbumPicker = false
              },
              shape = RoundedCornerShape(14.dp),
              color = MaterialTheme.colorScheme.surfaceContainerLow,
              modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp),
            ) {
              Row(
                modifier = Modifier.padding(14.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
              ) {
                Column {
                  Text(album.title, style = MaterialTheme.typography.titleSmall)
                  Text(
                    "${album.mediaCount} moments",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                  )
                }
                Icon(
                  imageVector = Icons.Outlined.CreateNewFolder,
                  contentDescription = null,
                  tint = MaterialTheme.colorScheme.primary,
                )
              }
            }
          }
          Spacer(modifier = Modifier.height(8.dp))
          TextButton(
            onClick = {
              showAlbumPicker = false
              onOpenCreateAlbum()
            },
            modifier = Modifier.fillMaxWidth(),
          ) {
            Text("+ Create New Album")
          }
          Spacer(modifier = Modifier.height(16.dp))
        }
      }
    }
  }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun FeaturedHeroMomentCard(
  item: MediaItem,
  isSelected: Boolean,
  isSelectionMode: Boolean,
  onClick: () -> Unit,
  onLongClick: () -> Unit,
  onToggleFavorite: () -> Unit,
  modifier: Modifier = Modifier,
) {
  Box(
    modifier =
      modifier
        .fillMaxWidth()
        .aspectRatio(4f / 3f)
        .clip(RoundedCornerShape(22.dp))
        .border(
          width = if (isSelected) 3.dp else 0.dp,
          color = if (isSelected) MaterialTheme.colorScheme.primary else Color.Transparent,
          shape = RoundedCornerShape(22.dp),
        )
        .combinedClickable(onClick = onClick, onLongClick = onLongClick)
        .testTag("home_featured_card_${item.id}"),
  ) {
    MomentMediaImage(
      item = item,
      contentDescription = item.title,
      contentScale = ContentScale.Crop,
      modifier = Modifier.fillMaxSize(),
    )

    Box(
      modifier =
        Modifier
          .fillMaxSize()
          .background(
            Brush.verticalGradient(
              colors = listOf(Color.Transparent, Color.Black.copy(alpha = 0.68f)),
              startY = 120f,
            )
          )
    )

    // Top-right favorite / selection badge
    if (isSelectionMode) {
      Icon(
        imageVector = Icons.Filled.CheckCircle,
        contentDescription = if (isSelected) "Selected" else "Not selected",
        tint = if (isSelected) MaterialTheme.colorScheme.primary else Color.White.copy(alpha = 0.7f),
        modifier = Modifier.align(Alignment.TopEnd).padding(14.dp).size(26.dp),
      )
    } else {
      IconButton(
        onClick = onToggleFavorite,
        modifier =
          Modifier
            .align(Alignment.TopEnd)
            .padding(8.dp)
            .size(48.dp)
            .testTag("featured_favorite_btn"),
      ) {
        Box(
          modifier =
            Modifier
              .size(36.dp)
              .clip(CircleShape)
              .background(Color.Black.copy(alpha = 0.36f)),
          contentAlignment = Alignment.Center,
        ) {
          Icon(
            imageVector = if (item.isFavorite) Icons.Filled.Favorite else Icons.Outlined.FavoriteBorder,
            contentDescription = "Favorite",
            tint = if (item.isFavorite) Color(0xFFFF7A59) else Color.White,
            modifier = Modifier.size(18.dp),
          )
        }
      }
    }

    Column(
      modifier = Modifier.align(Alignment.BottomStart).padding(16.dp),
    ) {
      Surface(
        shape = RoundedCornerShape(9999.dp),
        color = Color.Black.copy(alpha = 0.45f),
      ) {
        Text(
          text = "${item.locationName} • ${item.cameraModel}",
          style = MaterialTheme.typography.labelSmall,
          color = Color.White,
          modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
        )
      }
      Spacer(modifier = Modifier.height(6.dp))
      Text(
        text = item.title,
        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
        color = Color.White,
        maxLines = 1,
        overflow = TextOverflow.Ellipsis,
      )
      Text(
        text = item.displayDate,
        style = MaterialTheme.typography.bodySmall,
        color = Color.White.copy(alpha = 0.8f),
      )
    }
  }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun MediaGridRow(
  items: List<MediaItem>,
  columns: Int,
  selectedIds: Set<String>,
  isSelectionMode: Boolean,
  onMediaClick: (MediaItem) -> Unit,
  onToggleSelection: (String) -> Unit,
) {
  Row(
    modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 4.dp),
    horizontalArrangement = Arrangement.spacedBy(8.dp),
  ) {
    items.forEach { item ->
      val isSelected = item.id in selectedIds
      Box(
        modifier =
          Modifier
            .weight(1f)
            .aspectRatio(1f)
            .clip(RoundedCornerShape(16.dp))
            .background(MaterialTheme.colorScheme.surfaceContainerHigh)
            .border(
              width = if (isSelected) 3.dp else 0.dp,
              color = if (isSelected) MaterialTheme.colorScheme.primary else Color.Transparent,
              shape = RoundedCornerShape(16.dp),
            )
            .combinedClickable(
              onClick = {
                if (isSelectionMode) onToggleSelection(item.id) else onMediaClick(item)
              },
              onLongClick = { onToggleSelection(item.id) },
            )
            .testTag("home_grid_item_${item.id}"),
      ) {
        MomentMediaImage(
          item = item,
          contentDescription = item.title,
          contentScale = ContentScale.Crop,
          modifier = Modifier.fillMaxSize(),
        )

        if (item.mediaType == MediaType.VIDEO) {
          Surface(
            shape = RoundedCornerShape(9999.dp),
            color = Color.Black.copy(alpha = 0.62f),
            modifier = Modifier.align(Alignment.BottomEnd).padding(8.dp),
          ) {
            Row(
              modifier = Modifier.padding(horizontal = 7.dp, vertical = 3.dp),
              verticalAlignment = Alignment.CenterVertically,
            ) {
              Icon(
                imageVector = Icons.Filled.PlayArrow,
                contentDescription = null,
                tint = Color.White,
                modifier = Modifier.size(12.dp),
              )
              Spacer(modifier = Modifier.width(2.dp))
              Text(
                text = item.formattedDuration,
                style = MaterialTheme.typography.labelSmall.copy(fontSize = 10.sp),
                color = Color.White,
              )
            }
          }
        } else if (item.isRaw) {
          Surface(
            shape = RoundedCornerShape(6.dp),
            color = Color.Black.copy(alpha = 0.58f),
            modifier = Modifier.align(Alignment.TopStart).padding(8.dp),
          ) {
            Text(
              text = "RAW",
              style = MaterialTheme.typography.labelSmall.copy(fontSize = 9.sp, fontWeight = FontWeight.Bold),
              color = Color.White,
              modifier = Modifier.padding(horizontal = 5.dp, vertical = 2.dp),
            )
          }
        }

        if (item.isFavorite && !isSelectionMode) {
          Icon(
            imageVector = Icons.Filled.Favorite,
            contentDescription = "Favorite",
            tint = Color(0xFFFF7A59),
            modifier = Modifier.align(Alignment.TopEnd).padding(8.dp).size(16.dp),
          )
        }

        if (isSelectionMode) {
          Icon(
            imageVector = Icons.Filled.CheckCircle,
            contentDescription = if (isSelected) "Selected" else "Unselected",
            tint = if (isSelected) MaterialTheme.colorScheme.primary else Color.White.copy(alpha = 0.75f),
            modifier = Modifier.align(Alignment.TopEnd).padding(8.dp).size(22.dp),
          )
        }
      }
    }
    repeat((columns - items.size).coerceAtLeast(0)) {
      Spacer(modifier = Modifier.weight(1f))
    }
  }
}

@Composable
private fun SelectionHeaderBar(
  count: Int,
  onClear: () -> Unit,
  onFavorite: () -> Unit,
  onAddToAlbum: () -> Unit,
  onMoveToVault: () -> Unit,
  onTrash: () -> Unit,
) {
  Surface(
    color = MaterialTheme.colorScheme.surfaceContainerHigh,
    modifier = Modifier.fillMaxWidth(),
  ) {
    Row(
      modifier =
        Modifier
          .fillMaxWidth()
          .padding(top = 38.dp, bottom = 10.dp, start = 12.dp, end = 12.dp),
      verticalAlignment = Alignment.CenterVertically,
      horizontalArrangement = Arrangement.SpaceBetween,
    ) {
      Row(verticalAlignment = Alignment.CenterVertically) {
        IconButton(onClick = onClear, modifier = Modifier.size(48.dp)) {
          Icon(Icons.Filled.Close, contentDescription = "Cancel selection")
        }
        Text(
          text = "$count selected",
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
        )
      }
      Row(verticalAlignment = Alignment.CenterVertically) {
        IconButton(onClick = onFavorite, modifier = Modifier.size(48.dp)) {
          Icon(Icons.Outlined.FavoriteBorder, contentDescription = "Favorite selected")
        }
        IconButton(onClick = onAddToAlbum, modifier = Modifier.size(48.dp)) {
          Icon(Icons.Outlined.CreateNewFolder, contentDescription = "Add to album")
        }
        IconButton(onClick = onMoveToVault, modifier = Modifier.size(48.dp)) {
          Icon(Icons.Filled.Lock, contentDescription = "Move to Vault")
        }
        IconButton(onClick = onTrash, modifier = Modifier.size(48.dp)) {
          Icon(
            Icons.Outlined.Delete,
            contentDescription = "Delete selected",
            tint = MaterialTheme.colorScheme.error,
          )
        }
      }
    }
  }
}

@Composable
private fun EmptyFilterState(
  filter: HomeFilterChip,
  onImportClick: () -> Unit,
  onResetFilter: () -> Unit,
) {
  Column(
    modifier = Modifier.fillMaxWidth().padding(32.dp),
    horizontalAlignment = Alignment.CenterHorizontally,
  ) {
    Icon(
      imageVector = Icons.Outlined.PhotoLibrary,
      contentDescription = null,
      tint = MaterialTheme.colorScheme.primary,
      modifier = Modifier.size(48.dp),
    )
    Spacer(modifier = Modifier.height(12.dp))
    Text(
      text = "No ${filter.label} moments yet",
      style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
    )
    Spacer(modifier = Modifier.height(6.dp))
    Text(
      text = "Import photos or videos from your device, or view your complete timeline.",
      style = MaterialTheme.typography.bodyMedium,
      color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
    Spacer(modifier = Modifier.height(16.dp))
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
      Button(onClick = onImportClick) { Text("Import Media") }
      if (filter != HomeFilterChip.ALL) {
        TextButton(onClick = onResetFilter) { Text("Show All") }
      }
    }
  }
}
