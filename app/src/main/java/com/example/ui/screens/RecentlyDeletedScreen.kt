package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.outlined.DeleteForever
import androidx.compose.material.icons.outlined.DeleteSweep
import androidx.compose.material.icons.outlined.RestoreFromTrash
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.model.MediaItem
import com.example.ui.components.MomentMediaImage
import com.example.ui.components.MomentSubScreenTopBar
import com.example.ui.theme.MomentBadgeGold

@Composable
fun RecentlyDeletedScreen(
  deletedMedia: List<MediaItem>,
  autoPurgeDays: Int,
  onAutoPurgeDaysChange: (Int) -> Unit,
  onBack: () -> Unit,
  onRestoreIds: (List<String>) -> Unit,
  onDeleteForeverIds: (List<String>) -> Unit,
  onEmptyTrash: () -> Unit,
) {
  BackHandler(onBack = onBack)

  val selectedIds = remember { mutableStateListOf<String>() }
  var showEmptyConfirm by remember { mutableStateOf(false) }
  var showDeleteConfirm by remember { mutableStateOf(false) }

  val targetIds =
    if (selectedIds.isNotEmpty()) selectedIds.toList() else deletedMedia.map { it.id }

  val totalMb = deletedMedia.sumOf { it.fileSizeBytes } / (1024f * 1024f)

  Scaffold(
    containerColor = MaterialTheme.colorScheme.background,
    topBar = {
      MomentSubScreenTopBar(
        title = "Recently Deleted",
        onBack = onBack,
        backTestTag = "trash_back_button",
        trailingContent = {
          if (deletedMedia.isNotEmpty()) {
            TextButton(
              onClick = {
                if (selectedIds.size == deletedMedia.size) selectedIds.clear()
                else {
                  selectedIds.clear()
                  selectedIds.addAll(deletedMedia.map { it.id })
                }
              },
              modifier = Modifier.testTag("trash_select_all_btn"),
            ) {
              Text(if (selectedIds.size == deletedMedia.size) "Deselect" else "Select All")
            }
            TextButton(
              onClick = { showEmptyConfirm = true },
              modifier = Modifier.testTag("trash_empty_btn"),
            ) {
              Text("Empty", color = MaterialTheme.colorScheme.error)
            }
          }
        },
      )
    },
    bottomBar = {
      if (deletedMedia.isNotEmpty()) {
        Surface(
          tonalElevation = 8.dp,
          color = MaterialTheme.colorScheme.surfaceContainerLow,
          modifier = Modifier.fillMaxWidth().navigationBarsPadding(),
        ) {
          Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 14.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
          ) {
            FilledTonalButton(
              onClick = { showDeleteConfirm = true },
              colors =
                ButtonDefaults.filledTonalButtonColors(
                  containerColor = MaterialTheme.colorScheme.errorContainer,
                  contentColor = MaterialTheme.colorScheme.onErrorContainer,
                ),
              shape = RoundedCornerShape(9999.dp),
              modifier = Modifier.weight(1f).height(50.dp).testTag("trash_delete_forever_btn"),
            ) {
              Icon(Icons.Outlined.DeleteForever, contentDescription = null, modifier = Modifier.size(18.dp))
              Spacer(modifier = Modifier.width(6.dp))
              Text(
                text = if (selectedIds.isEmpty()) "Delete All" else "Delete (${selectedIds.size})",
                style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
              )
            }

            Button(
              onClick = {
                onRestoreIds(targetIds)
                selectedIds.clear()
              },
              shape = RoundedCornerShape(9999.dp),
              modifier = Modifier.weight(1f).height(50.dp).testTag("restore_btn"),
            ) {
              Icon(Icons.Outlined.RestoreFromTrash, contentDescription = null, modifier = Modifier.size(18.dp))
              Spacer(modifier = Modifier.width(6.dp))
              Text(
                text = if (selectedIds.isEmpty()) "Restore All" else "Restore (${selectedIds.size})",
                style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
              )
            }
          }
        }
      }
    },
  ) { innerPadding ->
    LazyColumn(
      modifier = Modifier.fillMaxSize().padding(innerPadding),
      contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
    ) {
      // Retention Banner
      item {
        Surface(
          shape = RoundedCornerShape(18.dp),
          color = MaterialTheme.colorScheme.surfaceContainerLow,
          modifier = Modifier.fillMaxWidth().padding(bottom = 14.dp),
        ) {
          Column(modifier = Modifier.padding(16.dp)) {
            Row(
              modifier = Modifier.fillMaxWidth(),
              horizontalArrangement = Arrangement.SpaceBetween,
              verticalAlignment = Alignment.CenterVertically,
            ) {
              Column(modifier = Modifier.weight(1f)) {
                Text(
                  text = "Auto-Purge in $autoPurgeDays Days",
                  style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold),
                )
                Text(
                  text = "${deletedMedia.size} items • %.1f MB recoverable".format(totalMb),
                  style = MaterialTheme.typography.bodySmall,
                  color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
              }
              Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf(15, 30, 60).forEach { days ->
                  val active = autoPurgeDays == days
                  Surface(
                    onClick = { onAutoPurgeDaysChange(days) },
                    shape = RoundedCornerShape(9999.dp),
                    color =
                      if (active) MaterialTheme.colorScheme.primary
                      else MaterialTheme.colorScheme.surfaceContainerHigh,
                  ) {
                    Text(
                      text = "${days}d",
                      style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
                      color =
                        if (active) MaterialTheme.colorScheme.onPrimary
                        else MaterialTheme.colorScheme.onSurface,
                      modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                    )
                  }
                }
              }
            }
          }
        }
      }

      if (deletedMedia.isEmpty()) {
        item {
          Column(
            modifier = Modifier.fillMaxWidth().padding(vertical = 48.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
          ) {
            Icon(
              imageVector = Icons.Outlined.DeleteSweep,
              contentDescription = null,
              tint = MaterialTheme.colorScheme.primary,
              modifier = Modifier.size(56.dp),
            )
            Spacer(modifier = Modifier.height(12.dp))
            Text(
              text = "Trash is Empty",
              style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
              text = "Deleted photos and videos appear here before permanent removal.",
              style = MaterialTheme.typography.bodyMedium,
              color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
          }
        }
      } else {
        val rows = deletedMedia.chunked(3)
        items(rows, key = { "trash_${it.first().id}" }) { row ->
          Row(
            modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
          ) {
            row.forEach { item ->
              val isSelected = item.id in selectedIds
              val daysLeft = item.daysLeftInTrash(autoPurgeDays)
              Box(
                modifier =
                  Modifier
                    .weight(1f)
                    .aspectRatio(1f)
                    .clip(RoundedCornerShape(14.dp))
                    .border(
                      width = if (isSelected) 3.dp else 0.dp,
                      color = if (isSelected) MaterialTheme.colorScheme.primary else Color.Transparent,
                      shape = RoundedCornerShape(14.dp),
                    )
                    .clickable {
                      if (isSelected) selectedIds.remove(item.id) else selectedIds.add(item.id)
                    }
                    .testTag("trash_item_${item.id}"),
              ) {
                MomentMediaImage(
                  item = item,
                  contentDescription = item.title,
                  contentScale = ContentScale.Crop,
                  modifier = Modifier.fillMaxSize(),
                )

                Surface(
                  shape = RoundedCornerShape(9999.dp),
                  color =
                    if (daysLeft <= 2) MaterialTheme.colorScheme.error
                    else MomentBadgeGold,
                  modifier = Modifier.align(Alignment.BottomStart).padding(6.dp),
                ) {
                  Text(
                    text = if (daysLeft == 1) "1d left" else "${daysLeft}d",
                    style = MaterialTheme.typography.labelSmall.copy(
                      fontSize = 10.sp,
                      fontWeight = FontWeight.Bold,
                    ),
                    color = Color.White,
                    modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp),
                  )
                }

                Icon(
                  imageVector = Icons.Filled.CheckCircle,
                  contentDescription = if (isSelected) "Selected" else "Select item",
                  tint = if (isSelected) MaterialTheme.colorScheme.primary else Color.White.copy(alpha = 0.7f),
                  modifier = Modifier.align(Alignment.TopEnd).padding(6.dp).size(22.dp),
                )
              }
            }
            repeat(3 - row.size) { Spacer(modifier = Modifier.weight(1f)) }
          }
        }
      }
    }
  }

  if (showEmptyConfirm) {
    AlertDialog(
      onDismissRequest = { showEmptyConfirm = false },
      title = { Text("Empty Recently Deleted?") },
      text = { Text("All ${deletedMedia.size} items will be permanently removed from this device. This cannot be undone.") },
      confirmButton = {
        TextButton(
          onClick = {
            showEmptyConfirm = false
            selectedIds.clear()
            onEmptyTrash()
          }
        ) {
          Text("Empty Trash", color = MaterialTheme.colorScheme.error)
        }
      },
      dismissButton = {
        TextButton(onClick = { showEmptyConfirm = false }) { Text("Cancel") }
      },
    )
  }

  if (showDeleteConfirm) {
    AlertDialog(
      onDismissRequest = { showDeleteConfirm = false },
      title = { Text("Delete Permanently?") },
      text = { Text("${targetIds.size} item(s) will be permanently deleted from your device.") },
      confirmButton = {
        TextButton(
          onClick = {
            showDeleteConfirm = false
            onDeleteForeverIds(targetIds)
            selectedIds.clear()
          }
        ) {
          Text("Delete Forever", color = MaterialTheme.colorScheme.error)
        }
      },
      dismissButton = {
        TextButton(onClick = { showDeleteConfirm = false }) { Text("Cancel") }
      },
    )
  }
}
