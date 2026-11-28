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
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.outlined.PhotoLibrary
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.example.data.model.MediaItem
import com.example.ui.components.MomentMediaImage

@Composable
fun CreateAlbumScreen(
  availableMedia: List<MediaItem>,
  onBack: () -> Unit,
  onCreateAlbum: (title: String, description: String, selectedIds: List<String>) -> Unit,
) {
  BackHandler(onBack = onBack)

  var title by remember { mutableStateOf("") }
  var description by remember { mutableStateOf("") }
  val selectedIds = remember { mutableStateListOf<String>() }

  val coverItem =
    remember(selectedIds.toList(), availableMedia) {
      availableMedia.firstOrNull { it.id == selectedIds.firstOrNull() } ?: availableMedia.firstOrNull()
    }
  val grouped = remember(availableMedia) { availableMedia.groupBy { it.dateGroupLabel } }

  val handleCreate = {
    onCreateAlbum(
      title.ifBlank { "Autumn Memories" },
      description,
      selectedIds.toList(),
    )
  }

  Scaffold(
    containerColor = MaterialTheme.colorScheme.background,
    topBar = {
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .statusBarsPadding()
            .padding(horizontal = 16.dp, vertical = 12.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
      ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
          IconButton(
            onClick = onBack,
            modifier =
              Modifier
                .size(48.dp)
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.surfaceContainerHigh)
                .testTag("create_album_back"),
          ) {
            Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Go back")
          }
          Spacer(modifier = Modifier.width(12.dp))
          Text(
            text = "New Album",
            style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
          )
        }

        Button(
          onClick = handleCreate,
          shape = RoundedCornerShape(9999.dp),
          modifier = Modifier.height(44.dp).testTag("confirm_create_album_btn"),
        ) {
          Text("Create", style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold))
        }
      }
    },
    bottomBar = {
      Surface(
        tonalElevation = 8.dp,
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth().navigationBarsPadding(),
      ) {
        Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 12.dp)) {
          if (selectedIds.isNotEmpty()) {
            LazyRow(
              horizontalArrangement = Arrangement.spacedBy(8.dp),
              modifier = Modifier.padding(bottom = 10.dp),
            ) {
              items(selectedIds.toList(), key = { it }) { id ->
                val item = availableMedia.firstOrNull { it.id == id }
                if (item != null) {
                  MomentMediaImage(
                    item = item,
                    contentDescription = item.title,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.size(44.dp).clip(RoundedCornerShape(10.dp)),
                  )
                }
              }
            }
          }
          Button(
            onClick = handleCreate,
            shape = RoundedCornerShape(9999.dp),
            colors =
              ButtonDefaults.buttonColors(
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = MaterialTheme.colorScheme.onPrimary,
              ),
            modifier = Modifier.fillMaxWidth().height(52.dp).testTag("action_create_album"),
          ) {
            Text(
              text =
                if (selectedIds.isEmpty()) "Create Empty Album"
                else "Create Album (${selectedIds.size} selected)",
              style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
            )
          }
        }
      }
    },
  ) { innerPadding ->
    LazyColumn(
      modifier = Modifier.fillMaxSize().padding(innerPadding),
      contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
    ) {
      // Live Cover Preview
      item {
        Box(
          modifier =
            Modifier
              .fillMaxWidth()
              .height(170.dp)
              .clip(RoundedCornerShape(22.dp))
              .background(MaterialTheme.colorScheme.surfaceContainerHigh),
        ) {
          if (coverItem != null) {
            MomentMediaImage(
              item = coverItem,
              contentDescription = "Album cover preview",
              contentScale = ContentScale.Crop,
              modifier = Modifier.fillMaxSize(),
            )
          } else {
            Icon(
              imageVector = Icons.Outlined.PhotoLibrary,
              contentDescription = null,
              tint = MaterialTheme.colorScheme.onSurfaceVariant,
              modifier = Modifier.align(Alignment.Center).size(42.dp),
            )
          }
          Box(
            modifier =
              Modifier
                .fillMaxSize()
                .background(
                  Brush.verticalGradient(
                    listOf(Color.Transparent, Color.Black.copy(alpha = 0.65f))
                  )
                )
          )
          Column(modifier = Modifier.align(Alignment.BottomStart).padding(16.dp)) {
            Text(
              text = "COVER PREVIEW",
              style = MaterialTheme.typography.labelSmall,
              color = Color.White.copy(alpha = 0.78f),
            )
            Text(
              text = title.ifBlank { "Untitled Collection" },
              style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
              color = Color.White,
            )
          }
        }
        Spacer(modifier = Modifier.height(16.dp))
      }

      item {
        OutlinedTextField(
          value = title,
          onValueChange = { title = it },
          label = { Text("Album Title") },
          placeholder = { Text("e.g., Kyoto Autumn") },
          singleLine = true,
          shape = RoundedCornerShape(16.dp),
          colors =
            OutlinedTextFieldDefaults.colors(
              focusedBorderColor = MaterialTheme.colorScheme.primary,
              unfocusedBorderColor = MaterialTheme.colorScheme.outlineVariant,
            ),
          modifier = Modifier.fillMaxWidth().testTag("create_album_title_input"),
        )
        Spacer(modifier = Modifier.height(10.dp))
        OutlinedTextField(
          value = description,
          onValueChange = { description = it },
          label = { Text("Description (optional)") },
          placeholder = { Text("Add a short note about this collection") },
          maxLines = 2,
          shape = RoundedCornerShape(16.dp),
          colors =
            OutlinedTextFieldDefaults.colors(
              focusedBorderColor = MaterialTheme.colorScheme.primary,
              unfocusedBorderColor = MaterialTheme.colorScheme.outlineVariant,
            ),
          modifier = Modifier.fillMaxWidth().testTag("create_album_description_input"),
        )
        Spacer(modifier = Modifier.height(20.dp))
        Text(
          text = "Select Moments",
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
        )
        Spacer(modifier = Modifier.height(8.dp))
      }

      grouped.forEach { (dateLabel, items) ->
        item(key = "ca_hdr_$dateLabel") {
          Text(
            text = dateLabel,
            style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.SemiBold),
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(vertical = 8.dp),
          )
        }
        val rows = items.chunked(3)
        items(rows, key = { "ca_row_${dateLabel}_${it.first().id}" }) { row ->
          Row(
            modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
          ) {
            row.forEach { item ->
              val idx = selectedIds.indexOf(item.id)
              val isSelected = idx >= 0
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
                    .testTag("create_album_pick_${item.id}"),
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
                      .align(Alignment.TopEnd)
                      .padding(6.dp)
                      .size(24.dp)
                      .clip(CircleShape)
                      .background(
                        if (isSelected) MaterialTheme.colorScheme.primary
                        else Color.Black.copy(alpha = 0.4f)
                      )
                      .border(1.5.dp, Color.White, CircleShape),
                  contentAlignment = Alignment.Center,
                ) {
                  if (isSelected) {
                    Text(
                      text = "${idx + 1}",
                      style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
                      color = MaterialTheme.colorScheme.onPrimary,
                    )
                  }
                }
              }
            }
            repeat(3 - row.size) {
              Spacer(modifier = Modifier.weight(1f))
            }
          }
        }
      }
    }
  }
}
