package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.outlined.CameraAlt
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.DeleteOutline
import androidx.compose.material.icons.outlined.Edit
import androidx.compose.material.icons.outlined.FavoriteBorder
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.LocationOn
import androidx.compose.material.icons.outlined.Lock
import androidx.compose.material.icons.outlined.Share
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.ui.components.MomentMediaImage
import com.example.ui.components.shareMediaItem

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun PhotoViewerScreen(
  mediaList: List<MediaItem>,
  initialMediaId: String,
  startImmersiveDark: Boolean = false,
  onBack: () -> Unit,
  onEditClick: (MediaItem) -> Unit,
  onVideoClick: (MediaItem) -> Unit,
  onToggleFavorite: (MediaItem) -> Unit,
  onMoveToVault: (MediaItem) -> Unit,
  onDeleteToTrash: (MediaItem) -> Unit,
  onMediaViewed: (String) -> Unit,
) {
  val context = LocalContext.current
  val items = remember(mediaList) { mediaList.ifEmpty { emptyList() } }
  val startIndex = remember(items, initialMediaId) {
    items.indexOfFirst { it.id == initialMediaId }.coerceAtLeast(0)
  }

  var isImmersiveDark by remember(startImmersiveDark) { mutableStateOf(startImmersiveDark) }
  var showInfoSheet by remember { mutableStateOf(false) }

  BackHandler {
    if (isImmersiveDark) isImmersiveDark = false else onBack()
  }

  if (items.isEmpty()) {
    Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
      Text("Photo unavailable")
    }
    return
  }

  val pagerState = rememberPagerState(initialPage = startIndex, pageCount = { items.size })
  val currentItem = items[pagerState.currentPage]

  LaunchedEffect(currentItem.id) {
    onMediaViewed(currentItem.id)
  }

  val bgColor by animateColorAsState(
    targetValue = if (isImmersiveDark) Color.Black else MaterialTheme.colorScheme.background,
    label = "viewerBg",
  )
  val fgColor by animateColorAsState(
    targetValue = if (isImmersiveDark) Color.White else MaterialTheme.colorScheme.onSurface,
    label = "viewerFg",
  )

  Box(modifier = Modifier.fillMaxSize().background(bgColor)) {
    HorizontalPager(
      state = pagerState,
      modifier = Modifier.fillMaxSize(),
    ) { page ->
      val item = items[page]
      var scale by remember(item.id) { mutableFloatStateOf(1f) }
      var offset by remember(item.id) { mutableStateOf(Offset.Zero) }
      val transformState = rememberTransformableState { zoomChange, panChange, _ ->
        val nextScale = (scale * zoomChange).coerceIn(1f, 4f)
        scale = nextScale
        offset = if (nextScale > 1f) offset + panChange else Offset.Zero
      }

      Box(
        modifier =
          Modifier
            .fillMaxSize()
            .pointerInput(item.id) {
              detectTapGestures(
                onTap = { isImmersiveDark = !isImmersiveDark },
                onDoubleTap = {
                  if (scale > 1.1f) {
                    scale = 1f
                    offset = Offset.Zero
                  } else {
                    scale = 2.2f
                  }
                },
              )
            }
            .then(
              if (scale > 1.05f) Modifier.transformable(state = transformState)
              else Modifier
            )
            .testTag("viewer_photo_frame"),
        contentAlignment = Alignment.Center,
      ) {
        MomentMediaImage(
          item = item,
          contentDescription = item.title,
          contentScale = ContentScale.Fit,
          modifier =
            Modifier
              .fillMaxSize()
              .padding(
                top = if (isImmersiveDark) 0.dp else 72.dp,
                bottom = if (isImmersiveDark) 0.dp else 110.dp,
              )
              .graphicsLayer {
                scaleX = scale
                scaleY = scale
                translationX = offset.x
                translationY = offset.y
              },
        )

        if (item.mediaType == MediaType.VIDEO) {
          Surface(
            onClick = { onVideoClick(item) },
            shape = CircleShape,
            color = Color.Black.copy(alpha = 0.56f),
            modifier = Modifier.size(72.dp).testTag("viewer_play_video_btn"),
          ) {
            Box(contentAlignment = Alignment.Center) {
              Icon(
                imageVector = Icons.Filled.PlayArrow,
                contentDescription = "Play video",
                tint = Color.White,
                modifier = Modifier.size(38.dp),
              )
            }
          }
        }
      }
    }

    // Top Floating Chrome
    Row(
      modifier =
        Modifier
          .fillMaxWidth()
          .statusBarsPadding()
          .padding(horizontal = 16.dp, vertical = 12.dp),
      horizontalArrangement = Arrangement.SpaceBetween,
      verticalAlignment = Alignment.CenterVertically,
    ) {
      IconButton(
        onClick = {
          if (isImmersiveDark) isImmersiveDark = false else onBack()
        },
        modifier =
          Modifier
            .size(48.dp)
            .clip(CircleShape)
            .background(
              if (isImmersiveDark) Color.White.copy(alpha = 0.14f)
              else MaterialTheme.colorScheme.surfaceContainerHigh
            )
            .testTag("viewer_back_button"),
      ) {
        Icon(
          imageVector = Icons.AutoMirrored.Filled.ArrowBack,
          contentDescription = "Back to Album",
          tint = fgColor,
        )
      }

      Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
        IconButton(
          onClick = { isImmersiveDark = !isImmersiveDark },
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(
                if (isImmersiveDark) Color.White.copy(alpha = 0.14f)
                else MaterialTheme.colorScheme.surfaceContainerHigh
              )
              .testTag("viewer_toggle_dark_mode"),
        ) {
          Icon(
            imageVector = if (isImmersiveDark) Icons.Outlined.LightMode else Icons.Outlined.DarkMode,
            contentDescription = "Toggle immersive mode",
            tint = fgColor,
          )
        }

        IconButton(
          onClick = { onToggleFavorite(currentItem) },
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(
                if (isImmersiveDark) Color.White.copy(alpha = 0.14f)
                else MaterialTheme.colorScheme.surfaceContainerHigh
              )
              .testTag("viewer_favorite_button"),
        ) {
          Icon(
            imageVector = if (currentItem.isFavorite) Icons.Filled.Favorite else Icons.Outlined.FavoriteBorder,
            contentDescription = "Toggle favorite",
            tint = if (currentItem.isFavorite) Color(0xFFFF7A59) else fgColor,
          )
        }

        IconButton(
          onClick = { showInfoSheet = true },
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(
                if (isImmersiveDark) Color.White.copy(alpha = 0.14f)
                else MaterialTheme.colorScheme.surfaceContainerHigh
              )
              .testTag("viewer_info_button"),
        ) {
          Icon(
            imageVector = Icons.Outlined.Info,
            contentDescription = "Photo details",
            tint = fgColor,
          )
        }
      }
    }

    // Bottom Metadata & Actions Bar
    AnimatedVisibility(
      visible = true,
      enter = fadeIn(),
      exit = fadeOut(),
      modifier = Modifier.align(Alignment.BottomCenter),
    ) {
      Surface(
        color =
          if (isImmersiveDark) Color.Black.copy(alpha = 0.72f)
          else MaterialTheme.colorScheme.surfaceContainerLow.copy(alpha = 0.96f),
        shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        modifier = Modifier.fillMaxWidth(),
      ) {
        Column(
          modifier =
            Modifier
              .fillMaxWidth()
              .navigationBarsPadding()
              .padding(horizontal = 20.dp, vertical = 14.dp),
        ) {
          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
          ) {
            Column(modifier = Modifier.weight(1f)) {
              Text(
                text = currentItem.title,
                style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
                color = fgColor,
              )
              Text(
                text = "${currentItem.displayDate} • ${currentItem.locationName}",
                style = MaterialTheme.typography.bodySmall,
                color = if (isImmersiveDark) Color.White.copy(alpha = 0.72f) else MaterialTheme.colorScheme.onSurfaceVariant,
              )
            }
            if (currentItem.isRaw) {
              Surface(
                shape = RoundedCornerShape(8.dp),
                color = MaterialTheme.colorScheme.primary.copy(alpha = 0.18f),
              ) {
                Text(
                  text = currentItem.formatLabel,
                  style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
                  color = MaterialTheme.colorScheme.primary,
                  modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
                )
              }
            }
          }

          Spacer(modifier = Modifier.height(12.dp))

          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceEvenly,
          ) {
            ViewerActionButton(
              icon = Icons.Outlined.Share,
              label = "Share",
              tint = fgColor,
              onClick = { shareMediaItem(context, currentItem) },
              testTag = "viewer_share_button",
            )
            ViewerActionButton(
              icon = Icons.Outlined.Edit,
              label = "Edit",
              tint = fgColor,
              onClick = { onEditClick(currentItem) },
              testTag = "viewer_edit_button",
            )
            ViewerActionButton(
              icon = Icons.Outlined.Lock,
              label = "Vault",
              tint = fgColor,
              onClick = {
                onMoveToVault(currentItem)
                onBack()
              },
              testTag = "viewer_vault_button",
            )
            ViewerActionButton(
              icon = Icons.Outlined.DeleteOutline,
              label = "Delete",
              tint = MaterialTheme.colorScheme.error,
              onClick = {
                onDeleteToTrash(currentItem)
                onBack()
              },
              testTag = "viewer_delete_button",
            )
          }
        }
      }
    }
  }

  if (showInfoSheet) {
    ModalBottomSheet(onDismissRequest = { showInfoSheet = false }) {
      Column(
        modifier =
          Modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = 24.dp, vertical = 12.dp),
      ) {
        Text(
          text = currentItem.title,
          style = MaterialTheme.typography.headlineSmall.copy(fontWeight = FontWeight.Bold),
        )
        Text(
          text = currentItem.displayDate,
          style = MaterialTheme.typography.bodyMedium,
          color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Spacer(modifier = Modifier.height(16.dp))

        Surface(
          shape = RoundedCornerShape(18.dp),
          color = MaterialTheme.colorScheme.surfaceContainerLow,
          modifier = Modifier.fillMaxWidth(),
        ) {
          Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
              Icon(Icons.Outlined.CameraAlt, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
              Spacer(modifier = Modifier.width(10.dp))
              Column {
                Text(currentItem.cameraModel, style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold))
                Text(currentItem.lensInfo, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
              }
            }
            Row(
              modifier = Modifier.fillMaxWidth(),
              horizontalArrangement = Arrangement.SpaceBetween,
            ) {
              ExifChip(currentItem.aperture)
              ExifChip(currentItem.shutterSpeed)
              ExifChip(currentItem.iso)
              ExifChip(currentItem.formattedFileSize)
            }
            Text(
              text = "${currentItem.megapixelLabel} • ${currentItem.formatLabel}",
              style = MaterialTheme.typography.bodySmall,
              color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
          }
        }

        Spacer(modifier = Modifier.height(12.dp))

        Surface(
          shape = RoundedCornerShape(18.dp),
          color = MaterialTheme.colorScheme.surfaceContainerLow,
          modifier = Modifier.fillMaxWidth(),
        ) {
          Row(
            modifier = Modifier.padding(16.dp),
            verticalAlignment = Alignment.CenterVertically,
          ) {
            Icon(Icons.Outlined.LocationOn, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
            Spacer(modifier = Modifier.width(10.dp))
            Column {
              Text(currentItem.locationName, style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.SemiBold))
              Text(
                text = "%.4f° N, %.4f° E".format(currentItem.latitude, currentItem.longitude),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
              )
            }
          }
        }

        if (currentItem.tags.isNotEmpty()) {
          Spacer(modifier = Modifier.height(14.dp))
          FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            currentItem.tags.forEach { tag ->
              Surface(
                shape = RoundedCornerShape(9999.dp),
                color = MaterialTheme.colorScheme.surfaceContainerHigh,
              ) {
                Text(
                  text = "#$tag",
                  style = MaterialTheme.typography.labelSmall,
                  modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
                )
              }
            }
          }
        }
        Spacer(modifier = Modifier.height(20.dp))
      }
    }
  }
}

@Composable
private fun ViewerActionButton(
  icon: ImageVector,
  label: String,
  tint: Color,
  onClick: () -> Unit,
  testTag: String,
) {
  Column(
    horizontalAlignment = Alignment.CenterHorizontally,
    modifier =
      Modifier
        .clip(RoundedCornerShape(14.dp))
        .clickable(onClick = onClick)
        .padding(horizontal = 14.dp, vertical = 6.dp)
        .testTag(testTag),
  ) {
    Icon(imageVector = icon, contentDescription = label, tint = tint, modifier = Modifier.size(22.dp))
    Spacer(modifier = Modifier.height(3.dp))
    Text(text = label, style = MaterialTheme.typography.labelSmall, color = tint)
  }
}

@Composable
private fun ExifChip(value: String) {
  Surface(
    shape = RoundedCornerShape(10.dp),
    color = MaterialTheme.colorScheme.surfaceContainerHigh,
  ) {
    Text(
      text = value,
      style = MaterialTheme.typography.labelMedium.copy(fontWeight = FontWeight.SemiBold),
      modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
    )
  }
}
