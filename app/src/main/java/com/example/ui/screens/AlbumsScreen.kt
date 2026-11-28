package com.example.ui.screens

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
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.outlined.FavoriteBorder
import androidx.compose.material.icons.outlined.Hd
import androidx.compose.material.icons.outlined.Lock
import androidx.compose.material.icons.outlined.PhotoAlbum
import androidx.compose.material.icons.outlined.Videocam
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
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
import com.example.data.model.Album
import com.example.data.model.HomeFilterChip
import com.example.ui.MomentUiState
import com.example.ui.components.MomentBrandTopBar
import com.example.ui.components.MomentDrawableOrUriImage

@Composable
fun AlbumsScreen(
  uiState: MomentUiState,
  onAlbumClick: (Album) -> Unit,
  onCreateAlbumClick: () -> Unit,
  onSmartCategoryClick: (HomeFilterChip) -> Unit,
  onOpenVaultClick: () -> Unit,
  onOpenSearch: () -> Unit,
  onOpenSettings: () -> Unit,
  onToggleThemeMode: () -> Unit,
  contentPadding: PaddingValues = PaddingValues(0.dp),
) {
  val albumRows = uiState.albums.chunked(2)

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
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp)
            .padding(bottom = 18.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
      ) {
        Column {
          Text(
            text = "COLLECTIONS",
            style = MaterialTheme.typography.labelSmall.copy(
              letterSpacing = 1.6.sp,
              fontWeight = FontWeight.Bold,
            ),
            color = MaterialTheme.colorScheme.primary,
          )
          Text(
            text = "Albums",
            style = MaterialTheme.typography.displayMedium.copy(fontWeight = FontWeight.ExtraBold),
            color = MaterialTheme.colorScheme.onSurface,
          )
        }

        Button(
          onClick = onCreateAlbumClick,
          shape = RoundedCornerShape(9999.dp),
          colors =
            ButtonDefaults.buttonColors(
              containerColor = MaterialTheme.colorScheme.primary,
              contentColor = MaterialTheme.colorScheme.onPrimary,
            ),
          contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
          modifier = Modifier.height(48.dp).testTag("btn_new_album"),
        ) {
          Icon(Icons.Filled.Add, contentDescription = null, modifier = Modifier.size(18.dp))
          Spacer(modifier = Modifier.width(6.dp))
          Text(
            text = "New Album",
            style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
          )
        }
      }
    }

    // Smart Categories Strip
    item {
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .horizontalScroll(rememberScrollState())
            .padding(horizontal = 20.dp)
            .padding(bottom = 22.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
      ) {
        SmartAlbumPill(
          icon = Icons.Outlined.FavoriteBorder,
          label = "Favorites",
          count = uiState.favoritesMedia.size,
          onClick = { onSmartCategoryClick(HomeFilterChip.FAVORITES) },
          testTag = "smart_pill_favorites",
        )
        SmartAlbumPill(
          icon = Icons.Outlined.Videocam,
          label = "Videos",
          count = uiState.videoMedia.size,
          onClick = { onSmartCategoryClick(HomeFilterChip.VIDEOS) },
          testTag = "smart_pill_videos",
        )
        SmartAlbumPill(
          icon = Icons.Outlined.Hd,
          label = "RAW Studio",
          count = uiState.galleryMedia.count { it.isRaw },
          onClick = { onSmartCategoryClick(HomeFilterChip.RAW) },
          testTag = "smart_pill_raw",
        )
        SmartAlbumPill(
          icon = Icons.Outlined.Lock,
          label = "Vault",
          count = uiState.vaultMedia.size,
          onClick = onOpenVaultClick,
          testTag = "smart_pill_vault",
        )
      }
    }

    if (uiState.albums.isEmpty()) {
      item {
        Column(
          modifier = Modifier.fillMaxWidth().padding(32.dp),
          horizontalAlignment = Alignment.CenterHorizontally,
        ) {
          Icon(
            imageVector = Icons.Outlined.PhotoAlbum,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(48.dp),
          )
          Spacer(modifier = Modifier.height(12.dp))
          Text(
            text = "No albums created yet",
            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
          )
          Spacer(modifier = Modifier.height(8.dp))
          Button(onClick = onCreateAlbumClick) { Text("Create Your First Album") }
        }
      }
    } else {
      items(albumRows, key = { row -> row.first().id }) { row ->
        Row(
          modifier =
            Modifier
              .fillMaxWidth()
              .padding(horizontal = 20.dp, vertical = 7.dp),
          horizontalArrangement = Arrangement.spacedBy(14.dp),
        ) {
          row.forEach { album ->
            AlbumCard(
              album = album,
              onClick = { onAlbumClick(album) },
              modifier = Modifier.weight(1f),
            )
          }
          if (row.size == 1) {
            Spacer(modifier = Modifier.weight(1f))
          }
        }
      }
    }
  }
}

@Composable
private fun AlbumCard(
  album: Album,
  onClick: () -> Unit,
  modifier: Modifier = Modifier,
) {
  Column(
    modifier =
      modifier
        .clip(RoundedCornerShape(20.dp))
        .clickable(onClick = onClick)
        .testTag("album_card_${album.id}"),
  ) {
    Box(
      modifier =
        Modifier
          .fillMaxWidth()
          .aspectRatio(0.92f)
          .clip(RoundedCornerShape(20.dp))
          .background(MaterialTheme.colorScheme.surfaceContainerHigh),
    ) {
      MomentDrawableOrUriImage(
        drawableName = album.coverDrawableName,
        uriString = album.coverUriString,
        contentDescription = album.title,
        contentScale = ContentScale.Crop,
        modifier = Modifier.fillMaxSize(),
      )

      Box(
        modifier =
          Modifier
            .fillMaxSize()
            .background(
              Brush.verticalGradient(
                colors = listOf(Color.Transparent, Color.Black.copy(alpha = 0.62f)),
                startY = 140f,
              )
            )
      )

      Surface(
        shape = RoundedCornerShape(9999.dp),
        color = Color.Black.copy(alpha = 0.48f),
        modifier = Modifier.align(Alignment.TopEnd).padding(10.dp),
      ) {
        Text(
          text = "${album.mediaCount}",
          style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
          color = Color.White,
          modifier = Modifier.padding(horizontal = 9.dp, vertical = 4.dp),
        )
      }

      Column(
        modifier = Modifier.align(Alignment.BottomStart).padding(14.dp),
      ) {
        Text(
          text = album.title,
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
          color = Color.White,
          maxLines = 1,
          overflow = TextOverflow.Ellipsis,
        )
        if (album.description.isNotBlank()) {
          Text(
            text = album.description,
            style = MaterialTheme.typography.bodySmall,
            color = Color.White.copy(alpha = 0.78f),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
          )
        }
      }
    }
  }
}

@Composable
private fun SmartAlbumPill(
  icon: ImageVector,
  label: String,
  count: Int,
  onClick: () -> Unit,
  testTag: String,
) {
  Surface(
    onClick = onClick,
    shape = RoundedCornerShape(16.dp),
    color = MaterialTheme.colorScheme.surfaceContainerLow,
    modifier = Modifier.testTag(testTag),
  ) {
    Row(
      modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
      verticalAlignment = Alignment.CenterVertically,
      horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
      Icon(
        imageVector = icon,
        contentDescription = null,
        tint = MaterialTheme.colorScheme.primary,
        modifier = Modifier.size(18.dp),
      )
      Column {
        Text(
          text = label,
          style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.SemiBold),
          color = MaterialTheme.colorScheme.onSurface,
        )
        Text(
          text = "$count items",
          style = MaterialTheme.typography.labelSmall,
          color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
      }
    }
  }
}
