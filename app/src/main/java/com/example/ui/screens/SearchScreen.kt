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
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.History
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.SearchOff
import androidx.compose.material3.AssistChip
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.model.MediaItem
import com.example.data.model.MediaType
import com.example.ui.MomentUiState
import com.example.ui.components.MomentMediaImage
import com.example.ui.theme.LocalIsAmoledDark

@Composable
fun SearchScreen(
  uiState: MomentUiState,
  onBack: () -> Unit,
  onQueryChange: (String) -> Unit,
  onQuerySubmit: (String) -> Unit,
  onClearHistory: () -> Unit,
  onFilterTypeSelect: (String) -> Unit,
  onMediaClick: (MediaItem) -> Unit,
  onToggleThemeMode: () -> Unit,
  contentPadding: PaddingValues = PaddingValues(0.dp),
) {
  BackHandler(onBack = onBack)
  val isDark = LocalIsAmoledDark.current
  val filterTypes = listOf("All", "Photos", "Videos", "RAW", "Favorites")
  val suggestedTags = listOf("Kyoto", "Torii", "Bamboo", "Matcha", "Leica Q3", "Pixel 8 Pro")
  val results = uiState.searchResults
  val rows = results.chunked(3)

  LazyColumn(
    modifier = Modifier.fillMaxSize().background(MaterialTheme.colorScheme.background),
    contentPadding =
      PaddingValues(bottom = contentPadding.calculateBottomPadding() + 100.dp),
  ) {
    item {
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .statusBarsPadding()
            .padding(horizontal = 16.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
      ) {
        IconButton(
          onClick = onBack,
          modifier =
            Modifier
              .size(48.dp)
              .clip(CircleShape)
              .background(MaterialTheme.colorScheme.surfaceContainerHigh)
              .testTag("search_back_button"),
        ) {
          Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Go Back")
        }

        Spacer(modifier = Modifier.width(10.dp))

        OutlinedTextField(
          value = uiState.searchQuery,
          onValueChange = onQueryChange,
          placeholder = { Text("Search moments, places, tags...") },
          leadingIcon = { Icon(Icons.Filled.Search, contentDescription = null) },
          trailingIcon = {
            if (uiState.searchQuery.isNotEmpty()) {
              IconButton(onClick = { onQueryChange("") }) {
                Icon(Icons.Filled.Close, contentDescription = "Clear search")
              }
            }
          },
          singleLine = true,
          shape = RoundedCornerShape(9999.dp),
          keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
          keyboardActions = KeyboardActions(onSearch = { onQuerySubmit(uiState.searchQuery) }),
          colors =
            OutlinedTextFieldDefaults.colors(
              focusedContainerColor = MaterialTheme.colorScheme.surfaceContainerLow,
              unfocusedContainerColor = MaterialTheme.colorScheme.surfaceContainerLow,
              focusedBorderColor = MaterialTheme.colorScheme.primary,
              unfocusedBorderColor = Color.Transparent,
            ),
          modifier = Modifier.weight(1f).testTag("search_input_field"),
        )

        Spacer(modifier = Modifier.width(6.dp))

        IconButton(
          onClick = onToggleThemeMode,
          modifier = Modifier.size(48.dp).testTag("search_theme_toggle"),
        ) {
          Icon(
            imageVector = if (isDark) Icons.Outlined.LightMode else Icons.Outlined.DarkMode,
            contentDescription = "Toggle Light or Dark Search",
          )
        }
      }
    }

    // Media Type Filters
    item {
      Row(
        modifier =
          Modifier
            .fillMaxWidth()
            .horizontalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 4.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
      ) {
        filterTypes.forEach { type ->
          val selected = uiState.searchFilterType == type
          FilterChip(
            selected = selected,
            onClick = { onFilterTypeSelect(type) },
            label = { Text(type, style = MaterialTheme.typography.labelMedium) },
            shape = RoundedCornerShape(9999.dp),
            colors =
              FilterChipDefaults.filterChipColors(
                selectedContainerColor = MaterialTheme.colorScheme.primary,
                selectedLabelColor = MaterialTheme.colorScheme.onPrimary,
              ),
            modifier = Modifier.testTag("search_filter_${type.lowercase()}"),
          )
        }
      }
    }

    // Recent Searches
    if (uiState.settings.recentSearches.isNotEmpty()) {
      item {
        Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 10.dp)) {
          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
          ) {
            Text(
              text = "Recent Searches",
              style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold),
            )
            TextButton(onClick = onClearHistory) {
              Text("Clear", style = MaterialTheme.typography.labelMedium)
            }
          }
          Row(
            modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
          ) {
            uiState.settings.recentSearches.forEach { term ->
              AssistChip(
                onClick = { onQuerySubmit(term) },
                leadingIcon = {
                  Icon(
                    imageVector = Icons.Outlined.History,
                    contentDescription = null,
                    modifier = Modifier.size(16.dp),
                  )
                },
                label = { Text(term) },
                shape = RoundedCornerShape(9999.dp),
              )
            }
          }
        }
      }
    }

    // Curated Tags
    item {
      Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 6.dp)) {
        Text(
          text = "Suggested Tags",
          style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold),
        )
        Spacer(modifier = Modifier.height(8.dp))
        Row(
          modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
          horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
          suggestedTags.forEach { tag ->
            Surface(
              onClick = { onQuerySubmit(tag) },
              shape = RoundedCornerShape(9999.dp),
              color = MaterialTheme.colorScheme.surfaceContainerHigh,
            ) {
              Text(
                text = "#$tag",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurface,
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp),
              )
            }
          }
        }
      }
      Spacer(modifier = Modifier.height(12.dp))
    }

    item {
      Row(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
      ) {
        Text(
          text = if (uiState.searchQuery.isBlank()) "All Matching Moments" else "Results",
          style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
        )
        Text(
          text = "${results.size} found",
          style = MaterialTheme.typography.labelMedium,
          color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
      }
    }

    if (results.isEmpty()) {
      item {
        Column(
          modifier = Modifier.fillMaxWidth().padding(36.dp),
          horizontalAlignment = Alignment.CenterHorizontally,
        ) {
          Icon(
            imageVector = Icons.Outlined.SearchOff,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(48.dp),
          )
          Spacer(modifier = Modifier.height(10.dp))
          Text(
            text = "No matching moments",
            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
          )
          Spacer(modifier = Modifier.height(4.dp))
          Text(
            text = "Try searching for \"Kyoto\", \"RAW\", \"Matcha\", or reset filters.",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
          )
          Spacer(modifier = Modifier.height(14.dp))
          TextButton(
            onClick = {
              onQueryChange("")
              onFilterTypeSelect("All")
            }
          ) {
            Text("Reset Search")
          }
        }
      }
    } else {
      items(rows, key = { "search_${it.first().id}" }) { row ->
        Row(
          modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 4.dp),
          horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
          row.forEach { item ->
            Box(
              modifier =
                Modifier
                  .weight(1f)
                  .aspectRatio(1f)
                  .clip(RoundedCornerShape(14.dp))
                  .clickable { onMediaClick(item) }
                  .testTag("search_result_${item.id}"),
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
                  color = Color.Black.copy(alpha = 0.65f),
                  modifier = Modifier.align(Alignment.BottomEnd).padding(6.dp),
                ) {
                  Row(
                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                  ) {
                    Icon(
                      Icons.Filled.PlayArrow,
                      contentDescription = null,
                      tint = Color.White,
                      modifier = Modifier.size(11.dp),
                    )
                    Text(
                      text = item.formattedDuration,
                      style = MaterialTheme.typography.labelSmall.copy(fontSize = 10.sp),
                      color = Color.White,
                    )
                  }
                }
              }
            }
          }
          repeat(3 - row.size) { Spacer(modifier = Modifier.weight(1f)) }
        }
      }
    }
  }
}
