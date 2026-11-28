package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.waitForUpOrCancellation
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
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.outlined.AutoFixHigh
import androidx.compose.material.icons.outlined.Compare
import androidx.compose.material.icons.outlined.Crop
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.FilterVintage
import androidx.compose.material.icons.outlined.Flip
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.RotateRight
import androidx.compose.material.icons.outlined.Tune
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.example.data.model.CropAspectRatio
import com.example.data.model.FilmPreset
import com.example.data.model.MediaItem
import com.example.data.model.PhotoEdits
import com.example.ui.components.MomentMediaImage
import com.example.ui.theme.MomentTerracottaWarm
import kotlin.math.roundToInt

private enum class EditorTab(val label: String, val icon: ImageVector) {
  ADJUST("Adjust", Icons.Outlined.Tune),
  PRESETS("Presets", Icons.Outlined.FilterVintage),
  CROP("Crop", Icons.Outlined.Crop),
  RETOUCH("Retouch", Icons.Outlined.AutoFixHigh),
}

private enum class AdjustParam(val label: String) {
  EXPOSURE("Exposure"),
  CONTRAST("Contrast"),
  HIGHLIGHTS("Highlights"),
  SHADOWS("Shadows"),
  WARMTH("Warmth"),
  SATURATION("Saturation"),
  TINT("Tint"),
  CLARITY("Clarity"),
}

@Composable
fun PhotoEditorScreen(
  mediaItem: MediaItem,
  onDiscard: () -> Unit,
  onSave: (PhotoEdits) -> Unit,
) {
  BackHandler(onBack = onDiscard)

  var edits by remember(mediaItem.id) { mutableStateOf(mediaItem.edits) }
  var isDarkCanvas by remember { mutableStateOf(true) }
  var activeTab by remember { mutableStateOf(EditorTab.ADJUST) }
  var selectedParam by remember { mutableStateOf(AdjustParam.EXPOSURE) }
  var isComparingOriginal by remember { mutableStateOf(false) }

  val bgColor by animateColorAsState(
    targetValue = if (isDarkCanvas) Color.Black else Color(0xFFFDF8F6),
    label = "editorBg",
  )
  val panelColor by animateColorAsState(
    targetValue = if (isDarkCanvas) Color(0xFF141312) else Color(0xFFF2EDEB),
    label = "editorPanel",
  )
  val fgColor by animateColorAsState(
    targetValue = if (isDarkCanvas) Color.White else Color(0xFF1C1B1A),
    label = "editorFg",
  )

  val paramValue =
    when (selectedParam) {
      AdjustParam.EXPOSURE -> edits.exposure
      AdjustParam.CONTRAST -> edits.contrast
      AdjustParam.HIGHLIGHTS -> edits.highlights
      AdjustParam.SHADOWS -> edits.shadows
      AdjustParam.WARMTH -> edits.warmth
      AdjustParam.SATURATION -> edits.saturation
      AdjustParam.TINT -> edits.tint
      AdjustParam.CLARITY -> edits.clarity
    }

  Column(
    modifier = Modifier.fillMaxSize().background(bgColor),
  ) {
    // Top Toolbar
    Row(
      modifier =
        Modifier
          .fillMaxWidth()
          .statusBarsPadding()
          .padding(horizontal = 16.dp, vertical = 10.dp),
      horizontalArrangement = Arrangement.SpaceBetween,
      verticalAlignment = Alignment.CenterVertically,
    ) {
      Row(verticalAlignment = Alignment.CenterVertically) {
        IconButton(
          onClick = onDiscard,
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(if (isDarkCanvas) Color(0xFF232220) else Color(0xFFE6E1DF))
              .testTag("editor_discard_button"),
        ) {
          Icon(
            imageVector = Icons.Filled.Close,
            contentDescription = "Discard changes and exit",
            tint = fgColor,
          )
        }
        Spacer(modifier = Modifier.width(8.dp))
        IconButton(
          onClick = { isDarkCanvas = !isDarkCanvas },
          modifier = Modifier.size(48.dp).testTag("editor_theme_toggle"),
        ) {
          Icon(
            imageVector = if (isDarkCanvas) Icons.Outlined.LightMode else Icons.Outlined.DarkMode,
            contentDescription = "Toggle Light or Dark Editor",
            tint = fgColor,
          )
        }
      }

      Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        if (edits.hasChanges()) {
          TextButton(
            onClick = { edits = PhotoEdits() },
            modifier = Modifier.testTag("editor_reset_button"),
          ) {
            Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(16.dp), tint = fgColor)
            Spacer(modifier = Modifier.width(4.dp))
            Text("Reset", color = fgColor)
          }
        }

        Button(
          onClick = { onSave(edits) },
          shape = RoundedCornerShape(9999.dp),
          colors =
            ButtonDefaults.buttonColors(
              containerColor = MomentTerracottaWarm,
              contentColor = Color.White,
            ),
          contentPadding = PaddingValues(horizontal = 20.dp, vertical = 10.dp),
          modifier = Modifier.height(44.dp).testTag("editor_save_button"),
        ) {
          Text("Save", style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold))
        }
      }
    }

    // Center Image Canvas + Hold-to-Compare
    Box(
      modifier =
        Modifier
          .weight(1f)
          .fillMaxWidth()
          .padding(horizontal = 20.dp, vertical = 8.dp),
      contentAlignment = Alignment.Center,
    ) {
      val aspectModifier =
        edits.cropAspectRatio.ratio?.let { Modifier.aspectRatio(it) } ?: Modifier.fillMaxSize()

      MomentMediaImage(
        item = mediaItem,
        contentDescription = mediaItem.title,
        contentScale = if (edits.cropAspectRatio == CropAspectRatio.ORIGINAL) ContentScale.Fit else ContentScale.Crop,
        editsOverride = if (isComparingOriginal) PhotoEdits() else edits,
        applyEdits = !isComparingOriginal,
        modifier =
          aspectModifier
            .clip(RoundedCornerShape(16.dp))
            .pointerInput(Unit) {
              awaitEachGesture {
                awaitFirstDown(requireUnconsumed = false)
                isComparingOriginal = true
                waitForUpOrCancellation()
                isComparingOriginal = false
              }
            },
      )

      Surface(
        shape = RoundedCornerShape(9999.dp),
        color = Color.Black.copy(alpha = 0.6f),
        modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 10.dp),
      ) {
        Row(
          modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
          verticalAlignment = Alignment.CenterVertically,
        ) {
          Icon(
            imageVector = Icons.Outlined.Compare,
            contentDescription = null,
            tint = Color.White,
            modifier = Modifier.size(14.dp),
          )
          Spacer(modifier = Modifier.width(6.dp))
          Text(
            text = if (isComparingOriginal) "ORIGINAL" else "HOLD TO COMPARE",
            style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
            color = Color.White,
          )
        }
      }
    }

    // Bottom Editing Deck
    Surface(
      color = panelColor,
      shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp),
      modifier = Modifier.fillMaxWidth(),
    ) {
      Column(
        modifier = Modifier.fillMaxWidth().navigationBarsPadding().padding(top = 14.dp, bottom = 12.dp),
      ) {
        when (activeTab) {
          EditorTab.ADJUST -> {
            Row(
              modifier = Modifier.fillMaxWidth().padding(horizontal = 24.dp),
              horizontalArrangement = Arrangement.SpaceBetween,
              verticalAlignment = Alignment.CenterVertically,
            ) {
              Text(
                text = selectedParam.label,
                style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
                color = fgColor,
              )
              Text(
                text = "%+d".format((paramValue * 100f).roundToInt()),
                style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
                color = MomentTerracottaWarm,
              )
            }

            Slider(
              value = paramValue,
              onValueChange = { newVal ->
                edits =
                  when (selectedParam) {
                    AdjustParam.EXPOSURE -> edits.copy(exposure = newVal)
                    AdjustParam.CONTRAST -> edits.copy(contrast = newVal)
                    AdjustParam.HIGHLIGHTS -> edits.copy(highlights = newVal)
                    AdjustParam.SHADOWS -> edits.copy(shadows = newVal)
                    AdjustParam.WARMTH -> edits.copy(warmth = newVal)
                    AdjustParam.SATURATION -> edits.copy(saturation = newVal)
                    AdjustParam.TINT -> edits.copy(tint = newVal)
                    AdjustParam.CLARITY -> edits.copy(clarity = newVal)
                  }
              },
              valueRange = -1f..1f,
              colors =
                SliderDefaults.colors(
                  thumbColor = MomentTerracottaWarm,
                  activeTrackColor = MomentTerracottaWarm,
                ),
              modifier = Modifier.padding(horizontal = 20.dp).testTag("editor_adjust_slider"),
            )

            Row(
              modifier =
                Modifier
                  .fillMaxWidth()
                  .horizontalScroll(rememberScrollState())
                  .padding(horizontal = 16.dp, vertical = 4.dp),
              horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
              AdjustParam.entries.forEach { param ->
                val active = param == selectedParam
                Surface(
                  onClick = { selectedParam = param },
                  shape = RoundedCornerShape(9999.dp),
                  color =
                    if (active) MomentTerracottaWarm
                    else if (isDarkCanvas) Color(0xFF252321)
                    else Color(0xFFE6E1DF),
                ) {
                  Text(
                    text = param.label,
                    style = MaterialTheme.typography.labelMedium.copy(fontWeight = FontWeight.SemiBold),
                    color = if (active) Color.White else fgColor,
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp),
                  )
                }
              }
            }
          }

          EditorTab.PRESETS -> {
            Row(
              modifier =
                Modifier
                  .fillMaxWidth()
                  .horizontalScroll(rememberScrollState())
                  .padding(horizontal = 20.dp, vertical = 8.dp),
              horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
              FilmPreset.entries.forEach { preset ->
                val selected = edits.presetId == preset.id
                Column(
                  horizontalAlignment = Alignment.CenterHorizontally,
                  modifier =
                    Modifier
                      .clickable { edits = edits.copy(presetId = preset.id) }
                      .testTag("editor_preset_${preset.id}"),
                ) {
                  Box(
                    modifier =
                      Modifier
                        .size(68.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .border(
                          width = if (selected) 2.5.dp else 0.dp,
                          color = if (selected) MomentTerracottaWarm else Color.Transparent,
                          shape = RoundedCornerShape(14.dp),
                        ),
                  ) {
                    MomentMediaImage(
                      item = mediaItem,
                      contentDescription = preset.label,
                      contentScale = ContentScale.Crop,
                      editsOverride = PhotoEdits(presetId = preset.id),
                      modifier = Modifier.fillMaxSize(),
                    )
                  }
                  Spacer(modifier = Modifier.height(6.dp))
                  Text(
                    text = preset.label,
                    style = MaterialTheme.typography.labelSmall.copy(
                      fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                    ),
                    color = if (selected) MomentTerracottaWarm else fgColor,
                  )
                }
              }
            }
          }

          EditorTab.CROP -> {
            Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 6.dp)) {
              Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
              ) {
                Surface(
                  onClick = { edits = edits.copy(rotationDegrees = (edits.rotationDegrees + 90) % 360) },
                  shape = RoundedCornerShape(14.dp),
                  color = if (isDarkCanvas) Color(0xFF252321) else Color(0xFFE6E1DF),
                  modifier = Modifier.weight(1f).testTag("editor_rotate_btn"),
                ) {
                  Row(
                    modifier = Modifier.padding(vertical = 12.dp),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically,
                  ) {
                    Icon(Icons.Outlined.RotateRight, contentDescription = null, tint = fgColor, modifier = Modifier.size(18.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text("Rotate 90°", style = MaterialTheme.typography.labelMedium, color = fgColor)
                  }
                }
                Surface(
                  onClick = { edits = edits.copy(flipHorizontal = !edits.flipHorizontal) },
                  shape = RoundedCornerShape(14.dp),
                  color = if (isDarkCanvas) Color(0xFF252321) else Color(0xFFE6E1DF),
                  modifier = Modifier.weight(1f).testTag("editor_flip_btn"),
                ) {
                  Row(
                    modifier = Modifier.padding(vertical = 12.dp),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically,
                  ) {
                    Icon(Icons.Outlined.Flip, contentDescription = null, tint = fgColor, modifier = Modifier.size(18.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text("Flip H", style = MaterialTheme.typography.labelMedium, color = fgColor)
                  }
                }
              }
              Spacer(modifier = Modifier.height(10.dp))
              Row(
                modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
              ) {
                CropAspectRatio.entries.forEach { ratio ->
                  val active = edits.cropAspectRatio == ratio
                  Surface(
                    onClick = { edits = edits.copy(cropAspectRatio = ratio) },
                    shape = RoundedCornerShape(9999.dp),
                    color =
                      if (active) MomentTerracottaWarm
                      else if (isDarkCanvas) Color(0xFF252321)
                      else Color(0xFFE6E1DF),
                  ) {
                    Text(
                      text = ratio.label,
                      style = MaterialTheme.typography.labelMedium,
                      color = if (active) Color.White else fgColor,
                      modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp),
                    )
                  }
                }
              }
            }
          }

          EditorTab.RETOUCH -> {
            Row(
              modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp),
              horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
              Surface(
                onClick = {
                  edits = edits.copy(exposure = 0.08f, contrast = 0.14f, clarity = 0.22f, warmth = 0.1f)
                },
                shape = RoundedCornerShape(16.dp),
                color = if (isDarkCanvas) Color(0xFF252321) else Color(0xFFE6E1DF),
                modifier = Modifier.weight(1f).testTag("editor_auto_enhance_btn"),
              ) {
                Column(modifier = Modifier.padding(14.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                  Icon(Icons.Outlined.AutoFixHigh, contentDescription = null, tint = MomentTerracottaWarm)
                  Spacer(modifier = Modifier.height(4.dp))
                  Text("Auto Enhance", style = MaterialTheme.typography.labelMedium, color = fgColor)
                }
              }
              Surface(
                onClick = {
                  edits = edits.copy(shadows = 0.25f, highlights = -0.18f, warmth = 0.15f)
                },
                shape = RoundedCornerShape(16.dp),
                color = if (isDarkCanvas) Color(0xFF252321) else Color(0xFFE6E1DF),
                modifier = Modifier.weight(1f),
              ) {
                Column(modifier = Modifier.padding(14.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                  Icon(Icons.Outlined.Tune, contentDescription = null, tint = MomentTerracottaWarm)
                  Spacer(modifier = Modifier.height(4.dp))
                  Text("HDR Balance", style = MaterialTheme.typography.labelMedium, color = fgColor)
                }
              }
            }
          }
        }

        Spacer(modifier = Modifier.height(10.dp))

        // Tool Category Tabs
        Row(
          modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp),
          horizontalArrangement = Arrangement.SpaceEvenly,
        ) {
          EditorTab.entries.forEach { tab ->
            val selected = activeTab == tab
            Column(
              horizontalAlignment = Alignment.CenterHorizontally,
              modifier =
                Modifier
                  .clip(RoundedCornerShape(14.dp))
                  .clickable { activeTab = tab }
                  .padding(horizontal = 14.dp, vertical = 6.dp)
                  .testTag("editor_tab_${tab.name.lowercase()}"),
            ) {
              Icon(
                imageVector = tab.icon,
                contentDescription = tab.label,
                tint = if (selected) MomentTerracottaWarm else fgColor.copy(alpha = 0.65f),
                modifier = Modifier.size(22.dp),
              )
              Spacer(modifier = Modifier.height(3.dp))
              Text(
                text = tab.label,
                style = MaterialTheme.typography.labelSmall.copy(
                  fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                ),
                color = if (selected) MomentTerracottaWarm else fgColor.copy(alpha = 0.65f),
              )
            }
          }
        }
      }
    }
  }
}
