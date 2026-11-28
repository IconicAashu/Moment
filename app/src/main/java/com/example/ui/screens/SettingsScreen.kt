package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.outlined.AutoAwesome
import androidx.compose.material.icons.outlined.CleaningServices
import androidx.compose.material.icons.outlined.DeleteOutline
import androidx.compose.material.icons.outlined.Key
import androidx.compose.material.icons.outlined.PlayCircle
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.model.SortOrder
import com.example.data.model.ThemeMode
import com.example.ui.MomentUiState
import com.example.ui.components.MomentSubScreenTopBar
import com.example.ui.theme.MomentSuccessEmerald

@Composable
fun SettingsScreen(
  uiState: MomentUiState,
  onBack: () -> Unit,
  onThemeModeSelect: (ThemeMode) -> Unit,
  onGridColumnsSelect: (Int) -> Unit,
  onDynamicColorToggle: (Boolean) -> Unit,
  onAnimationsToggle: (Boolean) -> Unit,
  onSortOrderSelect: (SortOrder) -> Unit,
  onAutoPlayMutedToggle: (Boolean) -> Unit,
  onAutoAlbumGroupingToggle: (Boolean) -> Unit,
  onOpenVault: () -> Unit,
  onOpenCreatePin: () -> Unit,
  onOpenTrash: () -> Unit,
  onOpenOnboarding: () -> Unit,
  onOpenEmptyShowcase: () -> Unit,
  onCleanCache: () -> Unit,
) {
  BackHandler(onBack = onBack)

  val settings = uiState.settings
  val photosMb = uiState.photosStorageBytes / (1024f * 1024f)
  val videosMb = uiState.videosStorageBytes / (1024f * 1024f)
  val trashMb = uiState.trashStorageBytes / (1024f * 1024f)
  val totalMb = (photosMb + videosMb + trashMb).coerceAtLeast(1f)

  LazyColumn(
    modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background),
    contentPadding = PaddingValues(bottom = 32.dp),
  ) {
    item {
      MomentSubScreenTopBar(
        title = "Settings",
        onBack = onBack,
        backTestTag = "settings_back_button",
      )
    }

    // 100% On-Device Privacy Banner
    item {
      Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 8.dp),
      ) {
        Row(
          modifier = Modifier.padding(18.dp),
          verticalAlignment = Alignment.CenterVertically,
        ) {
          Box(
            modifier =
              Modifier
                .size(48.dp)
                .clip(CircleShape)
                .background(MomentSuccessEmerald.copy(alpha = 0.14f)),
            contentAlignment = Alignment.Center,
          ) {
            Icon(
              imageVector = Icons.Filled.Shield,
              contentDescription = null,
              tint = MomentSuccessEmerald,
              modifier = Modifier.size(24.dp),
            )
          }
          Spacer(modifier = Modifier.width(14.dp))
          Column {
            Text(
              text = "100% On-Device & Private",
              style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
            )
            Text(
              text = "Your photos, albums, edits, and Private Vault remain strictly offline on this device.",
              style = MaterialTheme.typography.bodySmall,
              color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
          }
        }
      }
    }

    // Appearance Section
    item {
      SettingsSectionHeader("APPEARANCE")
      Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp),
      ) {
        Column(modifier = Modifier.padding(16.dp)) {
          Text("Color Theme", style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.SemiBold))
          Spacer(modifier = Modifier.height(10.dp))
          SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            val modes = listOf(ThemeMode.LIGHT to "Light", ThemeMode.DARK to "AMOLED", ThemeMode.SYSTEM to "System")
            modes.forEachIndexed { idx, (mode, label) ->
              SegmentedButton(
                selected = settings.themeMode == mode,
                onClick = { onThemeModeSelect(mode) },
                shape = SegmentedButtonDefaults.itemShape(index = idx, count = modes.size),
                modifier = Modifier.testTag("settings_theme_${mode.name.lowercase()}"),
              ) {
                Text(label, style = MaterialTheme.typography.labelMedium)
              }
            }
          }

          Spacer(modifier = Modifier.height(16.dp))
          Text("Timeline Grid Density", style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.SemiBold))
          Spacer(modifier = Modifier.height(10.dp))
          SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            val cols = listOf(2, 3, 4)
            cols.forEachIndexed { idx, count ->
              SegmentedButton(
                selected = settings.gridColumns == count,
                onClick = { onGridColumnsSelect(count) },
                shape = SegmentedButtonDefaults.itemShape(index = idx, count = cols.size),
                modifier = Modifier.testTag("settings_grid_$count"),
              ) {
                Text("${count}× Grid", style = MaterialTheme.typography.labelMedium)
              }
            }
          }

          Spacer(modifier = Modifier.height(14.dp))
          SettingsSwitchRow(
            title = "Material You Dynamic Color",
            subtitle = "Use wallpaper accent palette on Android 12+",
            checked = settings.dynamicColor,
            onCheckedChange = onDynamicColorToggle,
            testTag = "settings_dynamic_color_switch",
          )
          SettingsSwitchRow(
            title = "Expressive Transitions",
            subtitle = "Smooth fluid animations between views",
            checked = settings.animationsEnabled,
            onCheckedChange = onAnimationsToggle,
            testTag = "settings_animations_switch",
          )
        }
      }
    }

    // Library & Playback Section
    item {
      SettingsSectionHeader("LIBRARY & PLAYBACK")
      Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp),
      ) {
        Column(modifier = Modifier.padding(16.dp)) {
          Text("Default Sort Order", style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.SemiBold))
          Spacer(modifier = Modifier.height(10.dp))
          SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            val orders = listOf(
              SortOrder.NEWEST_FIRST to "Newest",
              SortOrder.OLDEST_FIRST to "Oldest",
              SortOrder.LARGEST_FIRST to "Size",
            )
            orders.forEachIndexed { idx, (order, label) ->
              SegmentedButton(
                selected = settings.sortOrder == order,
                onClick = { onSortOrderSelect(order) },
                shape = SegmentedButtonDefaults.itemShape(index = idx, count = orders.size),
              ) {
                Text(label, style = MaterialTheme.typography.labelMedium)
              }
            }
          }

          Spacer(modifier = Modifier.height(14.dp))
          SettingsSwitchRow(
            title = "Auto-Play Videos Muted",
            subtitle = "Start clips silently when opened",
            checked = settings.autoPlayMuted,
            onCheckedChange = onAutoPlayMutedToggle,
            testTag = "settings_autoplay_muted_switch",
          )
          SettingsSwitchRow(
            title = "Auto-Group by Location",
            subtitle = "Organize Kyoto & travel highlights automatically",
            checked = settings.autoAlbumGrouping,
            onCheckedChange = onAutoAlbumGroupingToggle,
            testTag = "settings_autogroup_switch",
          )
        }
      }
    }

    // Privacy & Security
    item {
      SettingsSectionHeader("PRIVACY & VAULT")
      Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp),
      ) {
        Column(modifier = Modifier.padding(vertical = 4.dp)) {
          SettingsNavRow(
            icon = Icons.Filled.Lock,
            title = "Private Folder",
            subtitle = "Open encrypted vault (${uiState.vaultMedia.size} items)",
            onClick = onOpenVault,
            testTag = "settings_private_folder",
          )
          SettingsNavRow(
            icon = Icons.Outlined.Key,
            title = "PIN Protection",
            subtitle = if (settings.isCustomPinConfigured) "Custom PIN active" else "Configure 4-digit Vault PIN",
            onClick = onOpenCreatePin,
            testTag = "settings_pin_protection",
          )
          SettingsNavRow(
            icon = Icons.Outlined.DeleteOutline,
            title = "Recently Deleted Management",
            subtitle = "${uiState.deletedMedia.size} items in trash",
            onClick = onOpenTrash,
            testTag = "settings_trash_management",
          )
        }
      }
    }

    // Storage Breakdown
    item {
      SettingsSectionHeader("ON-DEVICE STORAGE")
      Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp),
      ) {
        Column(modifier = Modifier.padding(18.dp)) {
          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Bottom,
          ) {
            Text(
              text = "%.1f MB Used".format(totalMb),
              style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
            )
            Text(
              text = "Local Gallery Database",
              style = MaterialTheme.typography.labelSmall,
              color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
          }
          Spacer(modifier = Modifier.height(10.dp))
          Row(
            modifier =
              Modifier
                .fillMaxWidth()
                .height(10.dp)
                .clip(RoundedCornerShape(9999.dp))
                .background(MaterialTheme.colorScheme.surfaceContainerHighest),
          ) {
            if (photosMb > 0) {
              Box(
                modifier =
                  Modifier
                    .weight((photosMb / totalMb).coerceAtLeast(0.05f))
                    .fillMaxSize()
                    .background(MaterialTheme.colorScheme.primary)
              )
            }
            if (videosMb > 0) {
              Box(
                modifier =
                  Modifier
                    .weight((videosMb / totalMb).coerceAtLeast(0.05f))
                    .fillMaxSize()
                    .background(MaterialTheme.colorScheme.tertiary)
              )
            }
            if (trashMb > 0) {
              Box(
                modifier =
                  Modifier
                    .weight((trashMb / totalMb).coerceAtLeast(0.05f))
                    .fillMaxSize()
                    .background(MaterialTheme.colorScheme.error)
              )
            }
          }
          Spacer(modifier = Modifier.height(10.dp))
          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
          ) {
            StorageLegendDot("Photos %.1f MB".format(photosMb), MaterialTheme.colorScheme.primary)
            StorageLegendDot("Videos %.1f MB".format(videosMb), MaterialTheme.colorScheme.tertiary)
            StorageLegendDot("Trash %.1f MB".format(trashMb), MaterialTheme.colorScheme.error)
          }
          Spacer(modifier = Modifier.height(14.dp))
          Button(
            onClick = onCleanCache,
            shape = RoundedCornerShape(9999.dp),
            modifier = Modifier.fillMaxWidth().height(48.dp).testTag("settings_clean_cache_btn"),
          ) {
            Icon(Icons.Outlined.CleaningServices, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(modifier = Modifier.width(8.dp))
            Text("Clean Temporary Cache")
          }
        }
      }
    }

    // Guides & Showcase
    item {
      SettingsSectionHeader("EXPERIENCE & PREVIEWS")
      Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp).navigationBarsPadding(),
      ) {
        Column(modifier = Modifier.padding(vertical = 4.dp)) {
          SettingsNavRow(
            icon = Icons.Outlined.PlayCircle,
            title = "First-Launch Onboarding & Permissions",
            subtitle = "Preview welcome & media permission flow",
            onClick = onOpenOnboarding,
            testTag = "settings_onboarding_preview",
          )
          SettingsNavRow(
            icon = Icons.Outlined.AutoAwesome,
            title = "Empty States Showcase",
            subtitle = "Gallery, Albums, Search, Favorites, Recent & Vault",
            onClick = onOpenEmptyShowcase,
            testTag = "settings_empty_showcase",
          )
        }
      }
    }
  }
}

@Composable
private fun SettingsSectionHeader(title: String) {
  Text(
    text = title,
    style = MaterialTheme.typography.labelSmall.copy(
      letterSpacing = 1.4.sp,
      fontWeight = FontWeight.Bold,
    ),
    color = MaterialTheme.colorScheme.primary,
    modifier = Modifier.padding(start = 24.dp, end = 20.dp, top = 22.dp, bottom = 8.dp),
  )
}

@Composable
private fun SettingsSwitchRow(
  title: String,
  subtitle: String,
  checked: Boolean,
  onCheckedChange: (Boolean) -> Unit,
  testTag: String,
) {
  Row(
    modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp),
    verticalAlignment = Alignment.CenterVertically,
    horizontalArrangement = Arrangement.SpaceBetween,
  ) {
    Column(modifier = Modifier.weight(1f).padding(end = 12.dp)) {
      Text(title, style = MaterialTheme.typography.bodyLarge.copy(fontWeight = FontWeight.Medium))
      Text(subtitle, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
    Switch(checked = checked, onCheckedChange = onCheckedChange, modifier = Modifier.testTag(testTag))
  }
}

@Composable
private fun SettingsNavRow(
  icon: ImageVector,
  title: String,
  subtitle: String,
  onClick: () -> Unit,
  testTag: String,
) {
  Row(
    modifier =
      Modifier
        .fillMaxWidth()
        .clickable(onClick = onClick)
        .padding(horizontal = 16.dp, vertical = 14.dp)
        .testTag(testTag),
    verticalAlignment = Alignment.CenterVertically,
    horizontalArrangement = Arrangement.SpaceBetween,
  ) {
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
      Box(
        modifier =
          Modifier
            .size(38.dp)
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.surfaceContainerHigh),
        contentAlignment = Alignment.Center,
      ) {
        Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(19.dp))
      }
      Spacer(modifier = Modifier.width(12.dp))
      Column {
        Text(title, style = MaterialTheme.typography.bodyLarge.copy(fontWeight = FontWeight.SemiBold))
        Text(subtitle, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
      }
    }
    Icon(Icons.Filled.ChevronRight, contentDescription = null, tint = MaterialTheme.colorScheme.onSurfaceVariant)
  }
}

@Composable
private fun StorageLegendDot(label: String, color: Color) {
  Row(verticalAlignment = Alignment.CenterVertically) {
    Box(modifier = Modifier.size(8.dp).clip(CircleShape).background(color))
    Spacer(modifier = Modifier.width(5.dp))
    Text(label, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
  }
}
