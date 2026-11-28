package com.example.ui.screens

import android.net.Uri
import android.widget.VideoView
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.outlined.VolumeOff
import androidx.compose.material.icons.automirrored.outlined.VolumeUp
import androidx.compose.material.icons.filled.Forward10
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.LockOpen
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Replay10
import androidx.compose.material.icons.outlined.AspectRatio
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.Repeat
import androidx.compose.material.icons.outlined.RepeatOne
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.example.data.model.MediaItem
import com.example.ui.components.MomentMediaImage
import com.example.ui.theme.MomentTerracottaWarm
import kotlinx.coroutines.delay

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VideoPlayerScreen(
  mediaItem: MediaItem,
  initialMuted: Boolean,
  onBack: () -> Unit,
  onMediaViewed: (String) -> Unit,
) {
  BackHandler(onBack = onBack)

  var isDarkCinema by remember { mutableStateOf(true) }
  var isPlaying by remember { mutableStateOf(true) }
  var isMuted by remember { mutableStateOf(initialMuted) }
  var isLooping by remember { mutableStateOf(true) }
  var isFitCrop by remember { mutableStateOf(false) }
  var isControlsLocked by remember { mutableStateOf(false) }
  var showInfoSheet by remember { mutableStateOf(false) }
  val speeds = listOf(0.5f, 1.0f, 1.25f, 1.5f, 2.0f)
  var speedIdx by remember { mutableIntStateOf(1) }

  val totalSeconds = mediaItem.durationSeconds.coerceAtLeast(12)
  var currentPositionSec by remember { mutableFloatStateOf(0f) }

  LaunchedEffect(mediaItem.id) {
    onMediaViewed(mediaItem.id)
  }

  // Simulated/synced playback ticker for bundled showcase clips
  LaunchedEffect(isPlaying, speedIdx, isLooping, mediaItem.uriString) {
    if (mediaItem.uriString.isNullOrBlank()) {
      while (isPlaying) {
        delay(100L)
        val step = 0.1f * speeds[speedIdx]
        val next = currentPositionSec + step
        if (next >= totalSeconds) {
          if (isLooping) currentPositionSec = 0f
          else {
            currentPositionSec = totalSeconds.toFloat()
            isPlaying = false
          }
        } else {
          currentPositionSec = next
        }
      }
    }
  }

  val infiniteTransition = rememberInfiniteTransition(label = "videoMotion")
  val kenBurnsScale by infiniteTransition.animateFloat(
    initialValue = 1.0f,
    targetValue = if (isPlaying) 1.08f else 1.0f,
    animationSpec = infiniteRepeatable(tween(9000, easing = LinearEasing), RepeatMode.Reverse),
    label = "kenBurns",
  )

  val bgColor by animateColorAsState(
    targetValue = if (isDarkCinema) Color.Black else Color(0xFFFDF8F6),
    label = "playerBg",
  )
  val fgColor by animateColorAsState(
    targetValue = if (isDarkCinema) Color.White else Color(0xFF1C1B1A),
    label = "playerFg",
  )

  Box(modifier = Modifier.fillMaxSize().background(bgColor)) {
    // Video Frame (real VideoView when user-imported URI exists, or smooth motion frame for bundled showcase clip)
    if (!mediaItem.uriString.isNullOrBlank()) {
      var videoViewRef by remember { mutableStateOf<VideoView?>(null) }
      AndroidView(
        factory = { ctx ->
          VideoView(ctx).apply {
            setVideoURI(Uri.parse(mediaItem.uriString))
            setOnPreparedListener { mp ->
              mp.isLooping = isLooping
              if (isMuted) mp.setVolume(0f, 0f) else mp.setVolume(1f, 1f)
              if (isPlaying) start()
            }
            videoViewRef = this
          }
        },
        update = { view ->
          if (isPlaying && !view.isPlaying) view.start()
          else if (!isPlaying && view.isPlaying) view.pause()
        },
        modifier = Modifier.fillMaxSize(),
      )
      LaunchedEffect(isPlaying) {
        while (isPlaying) {
          delay(250L)
          videoViewRef?.let { vv ->
            if (vv.duration > 0) currentPositionSec = vv.currentPosition / 1000f
          }
        }
      }
    } else {
      MomentMediaImage(
        item = mediaItem,
        contentDescription = mediaItem.title,
        contentScale = if (isFitCrop) ContentScale.Crop else ContentScale.Fit,
        modifier =
          Modifier
            .fillMaxSize()
            .graphicsLayer {
              if (isPlaying) {
                scaleX = kenBurnsScale
                scaleY = kenBurnsScale
              }
            },
      )
    }

    // Subtle dark gradient overlays for readability when controls are unlocked
    if (!isControlsLocked) {
      Box(
        modifier =
          Modifier
            .fillMaxWidth()
            .height(140.dp)
            .align(Alignment.TopCenter)
            .background(
              Brush.verticalGradient(listOf(Color.Black.copy(alpha = 0.65f), Color.Transparent))
            )
      )
      Box(
        modifier =
          Modifier
            .fillMaxWidth()
            .height(210.dp)
            .align(Alignment.BottomCenter)
            .background(
              Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.8f)))
            )
      )
    }

    // Top Bar
    Row(
      modifier =
        Modifier
          .fillMaxWidth()
          .statusBarsPadding()
          .padding(horizontal = 16.dp, vertical = 12.dp),
      horizontalArrangement = Arrangement.SpaceBetween,
      verticalAlignment = Alignment.CenterVertically,
    ) {
      if (!isControlsLocked) {
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
          IconButton(
            onClick = onBack,
            modifier =
              Modifier
                .size(48.dp)
                .clip(CircleShape)
                .background(Color.Black.copy(alpha = 0.45f))
                .testTag("video_back_button"),
          ) {
            Icon(
              imageVector = Icons.AutoMirrored.Filled.ArrowBack,
              contentDescription = "Back to Album",
              tint = Color.White,
            )
          }
          Spacer(modifier = Modifier.width(12.dp))
          Column {
            Text(
              text = mediaItem.title,
              style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
              color = if (isDarkCinema) Color.White else fgColor,
            )
            Text(
              text = "${mediaItem.formatLabel} • ${mediaItem.locationName}",
              style = MaterialTheme.typography.labelSmall,
              color = if (isDarkCinema) Color.White.copy(alpha = 0.78f) else fgColor.copy(alpha = 0.7f),
            )
          }
        }
      } else {
        Spacer(modifier = Modifier.weight(1f))
      }

      Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        if (!isControlsLocked) {
          IconButton(
            onClick = { isDarkCinema = !isDarkCinema },
            modifier =
              Modifier
                .size(48.dp)
                .clip(CircleShape)
                .background(Color.Black.copy(alpha = 0.45f))
                .testTag("video_theme_toggle"),
          ) {
            Icon(
              imageVector = if (isDarkCinema) Icons.Outlined.LightMode else Icons.Outlined.DarkMode,
              contentDescription = "Toggle Light or Dark Player",
              tint = Color.White,
            )
          }
          IconButton(
            onClick = { showInfoSheet = true },
            modifier =
              Modifier
                .size(48.dp)
                .clip(CircleShape)
                .background(Color.Black.copy(alpha = 0.45f))
                .testTag("video_info_button"),
          ) {
            Icon(Icons.Outlined.Info, contentDescription = "Archival Properties", tint = Color.White)
          }
        }

        IconButton(
          onClick = { isControlsLocked = !isControlsLocked },
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(Color.Black.copy(alpha = 0.45f))
              .testTag("video_lock_button"),
        ) {
          Icon(
            imageVector = if (isControlsLocked) Icons.Filled.Lock else Icons.Filled.LockOpen,
            contentDescription = if (isControlsLocked) "Unlock controls" else "Lock controls",
            tint = if (isControlsLocked) MomentTerracottaWarm else Color.White,
          )
        }
      }
    }

    // Center Transport Controls
    AnimatedVisibility(
      visible = !isControlsLocked,
      enter = fadeIn(),
      exit = fadeOut(),
      modifier = Modifier.align(Alignment.Center),
    ) {
      Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(24.dp),
      ) {
        IconButton(
          onClick = { currentPositionSec = (currentPositionSec - 10f).coerceAtLeast(0f) },
          modifier =
            Modifier
              .size(54.dp)
              .clip(CircleShape)
              .background(Color.Black.copy(alpha = 0.45f))
              .testTag("video_rewind_10"),
        ) {
          Icon(Icons.Filled.Replay10, contentDescription = "Rewind 10s", tint = Color.White, modifier = Modifier.size(28.dp))
        }

        Surface(
          onClick = { isPlaying = !isPlaying },
          shape = CircleShape,
          color = MomentTerracottaWarm,
          modifier = Modifier.size(72.dp).testTag("video_play_pause_btn"),
        ) {
          Box(contentAlignment = Alignment.Center) {
            Icon(
              imageVector = if (isPlaying) Icons.Filled.Pause else Icons.Filled.PlayArrow,
              contentDescription = if (isPlaying) "Pause" else "Play",
              tint = Color.White,
              modifier = Modifier.size(36.dp),
            )
          }
        }

        IconButton(
          onClick = { currentPositionSec = (currentPositionSec + 10f).coerceAtMost(totalSeconds.toFloat()) },
          modifier =
            Modifier
              .size(54.dp)
              .clip(CircleShape)
              .background(Color.Black.copy(alpha = 0.45f))
              .testTag("video_forward_10"),
        ) {
          Icon(Icons.Filled.Forward10, contentDescription = "Forward 10s", tint = Color.White, modifier = Modifier.size(28.dp))
        }
      }
    }

    // Bottom Scrubber & Utility Bar
    AnimatedVisibility(
      visible = !isControlsLocked,
      enter = fadeIn(),
      exit = fadeOut(),
      modifier = Modifier.align(Alignment.BottomCenter),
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
        ) {
          Text(
            text = formatDurationSec(currentPositionSec.toInt()),
            style = MaterialTheme.typography.labelMedium,
            color = Color.White,
          )
          Text(
            text = formatDurationSec(totalSeconds),
            style = MaterialTheme.typography.labelMedium,
            color = Color.White.copy(alpha = 0.72f),
          )
        }

        Slider(
          value = currentPositionSec,
          onValueChange = { currentPositionSec = it },
          valueRange = 0f..totalSeconds.toFloat(),
          colors =
            SliderDefaults.colors(
              thumbColor = MomentTerracottaWarm,
              activeTrackColor = MomentTerracottaWarm,
              inactiveTrackColor = Color.White.copy(alpha = 0.25f),
            ),
          modifier = Modifier.testTag("video_scrubber"),
        )

        Row(
          modifier = Modifier.fillMaxWidth(),
          horizontalArrangement = Arrangement.SpaceBetween,
          verticalAlignment = Alignment.CenterVertically,
        ) {
          Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Surface(
              onClick = { speedIdx = (speedIdx + 1) % speeds.size },
              shape = RoundedCornerShape(9999.dp),
              color = Color.White.copy(alpha = 0.14f),
              modifier = Modifier.testTag("video_speed_btn"),
            ) {
              Text(
                text = "${speeds[speedIdx]}×",
                style = MaterialTheme.typography.labelMedium.copy(fontWeight = FontWeight.Bold),
                color = Color.White,
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp),
              )
            }

            IconButton(
              onClick = { isMuted = !isMuted },
              modifier = Modifier.size(48.dp).testTag("video_mute_btn"),
            ) {
              Icon(
                imageVector = if (isMuted) Icons.AutoMirrored.Outlined.VolumeOff else Icons.AutoMirrored.Outlined.VolumeUp,
                contentDescription = if (isMuted) "Unmute" else "Mute",
                tint = Color.White,
              )
            }
          }

          Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            IconButton(
              onClick = { isLooping = !isLooping },
              modifier = Modifier.size(48.dp).testTag("video_loop_btn"),
            ) {
              Icon(
                imageVector = if (isLooping) Icons.Outlined.RepeatOne else Icons.Outlined.Repeat,
                contentDescription = "Toggle loop",
                tint = if (isLooping) MomentTerracottaWarm else Color.White,
              )
            }
            IconButton(
              onClick = { isFitCrop = !isFitCrop },
              modifier = Modifier.size(48.dp).testTag("video_aspect_btn"),
            ) {
              Icon(
                imageVector = Icons.Outlined.AspectRatio,
                contentDescription = "Toggle aspect fit or fill",
                tint = if (isFitCrop) MomentTerracottaWarm else Color.White,
              )
            }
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
            .padding(horizontal = 24.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
      ) {
        Text(
          text = "Archival Properties",
          style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
        )
        Text("Title: ${mediaItem.title}", style = MaterialTheme.typography.bodyMedium)
        Text("Capture: ${mediaItem.cameraModel} • ${mediaItem.lensInfo}", style = MaterialTheme.typography.bodyMedium)
        Text("Format: ${mediaItem.formatLabel} (${mediaItem.width} × ${mediaItem.height})", style = MaterialTheme.typography.bodyMedium)
        Text("Duration: ${mediaItem.formattedDuration} • Size: ${mediaItem.formattedFileSize}", style = MaterialTheme.typography.bodyMedium)
        Text("Location: ${mediaItem.locationName}", style = MaterialTheme.typography.bodyMedium)
        Spacer(modifier = Modifier.height(14.dp))
      }
    }
  }
}

private fun formatDurationSec(totalSec: Int): String {
  val m = totalSec / 60
  val s = totalSec % 60
  return "%d:%02d".format(m, s)
}
