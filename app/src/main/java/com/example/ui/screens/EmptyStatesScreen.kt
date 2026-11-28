package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.example.data.model.EmptyStateCategory
import com.example.ui.components.MomentSubScreenTopBar

@Composable
fun EmptyStatesScreen(
  selectedCategory: EmptyStateCategory,
  onSelectCategory: (EmptyStateCategory) -> Unit,
  onBack: () -> Unit,
  onBrowseCameraRoll: () -> Unit,
  onCreateAlbum: () -> Unit,
) {
  BackHandler(onBack = onBack)

  val (headline, description, primaryLabel, secondaryLabel) =
    when (selectedCategory) {
      EmptyStateCategory.GALLERY ->
        Quad(
          "Your Canvas Awaits",
          "Import photos and films from your device or capture new memories straight into your curated timeline.",
          "Browse Camera Roll",
          "Create Album",
        )
      EmptyStateCategory.ALBUMS ->
        Quad(
          "No Collections Yet",
          "Group trips, studio shoots, and quiet afternoons into bespoke editorial albums.",
          "Create Album",
          "Browse Camera Roll",
        )
      EmptyStateCategory.SEARCH ->
        Quad(
          "Nothing Found",
          "Try searching by location, camera lens, RAW format, or seasonal tags like Kyoto or Autumn.",
          "Browse Camera Roll",
          "Create Album",
        )
      EmptyStateCategory.FAVORITES ->
        Quad(
          "No Favorites Starred",
          "Tap the heart icon while viewing any photograph to curate your personal highlight reel.",
          "Browse Camera Roll",
          "Create Album",
        )
      EmptyStateCategory.RECENTLY_VIEWED ->
        Quad(
          "Quiet History",
          "Moments you open in the viewer or cinema player will appear here for quick recall.",
          "Browse Camera Roll",
          "Create Album",
        )
      EmptyStateCategory.PRIVATE_VAULT ->
        Quad(
          "Private Vault Is Empty",
          "Select any photo from your timeline and tap Vault to keep sensitive moments locked behind your PIN.",
          "Browse Camera Roll",
          "Create Album",
        )
    }

  Column(
    modifier =
      Modifier
        .fillMaxSize()
        .background(MaterialTheme.colorScheme.background)
        .navigationBarsPadding(),
  ) {
    MomentSubScreenTopBar(
      title = "Empty States",
      onBack = onBack,
      backTestTag = "empty_states_back_btn",
    )

    Row(
      modifier =
        Modifier
          .fillMaxWidth()
          .horizontalScroll(rememberScrollState())
          .padding(horizontal = 20.dp, vertical = 8.dp),
      horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
      EmptyStateCategory.entries.forEach { category ->
        val selected = category == selectedCategory
        FilterChip(
          selected = selected,
          onClick = { onSelectCategory(category) },
          label = { Text(category.label, style = MaterialTheme.typography.labelMedium) },
          shape = RoundedCornerShape(9999.dp),
          colors =
            FilterChipDefaults.filterChipColors(
              selectedContainerColor = MaterialTheme.colorScheme.primary,
              selectedLabelColor = MaterialTheme.colorScheme.onPrimary,
            ),
          modifier = Modifier.testTag("empty_chip_${category.name.lowercase()}"),
        )
      }
    }

    Box(
      modifier = Modifier.weight(1f).fillMaxWidth().padding(horizontal = 32.dp),
      contentAlignment = Alignment.Center,
    ) {
      Column(horizontalAlignment = Alignment.CenterHorizontally) {
        EditorialEmptyIllustration(category = selectedCategory)
        Spacer(modifier = Modifier.height(24.dp))
        Text(
          text = headline,
          style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold),
          textAlign = TextAlign.Center,
        )
        Spacer(modifier = Modifier.height(8.dp))
        Text(
          text = description,
          style = MaterialTheme.typography.bodyMedium,
          color = MaterialTheme.colorScheme.onSurfaceVariant,
          textAlign = TextAlign.Center,
        )
        Spacer(modifier = Modifier.height(26.dp))

        Button(
          onClick = {
            if (primaryLabel == "Create Album") onCreateAlbum() else onBrowseCameraRoll()
          },
          shape = RoundedCornerShape(9999.dp),
          modifier = Modifier.fillMaxWidth().height(52.dp).testTag("empty_primary_action_btn"),
        ) {
          Text(primaryLabel, style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold))
        }
        Spacer(modifier = Modifier.height(10.dp))
        FilledTonalButton(
          onClick = {
            if (secondaryLabel == "Create Album") onCreateAlbum() else onBrowseCameraRoll()
          },
          shape = RoundedCornerShape(9999.dp),
          modifier = Modifier.fillMaxWidth().height(50.dp).testTag("empty_secondary_action_btn"),
        ) {
          Text(secondaryLabel, style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.SemiBold))
        }
      }
    }
  }
}

@Composable
private fun EditorialEmptyIllustration(category: EmptyStateCategory) {
  val primary = MaterialTheme.colorScheme.primary
  val container = MaterialTheme.colorScheme.surfaceContainerHigh
  val outline = MaterialTheme.colorScheme.outlineVariant

  Canvas(modifier = Modifier.size(160.dp)) {
    val w = size.width
    val h = size.height
    drawCircle(
      color = primary.copy(alpha = 0.1f),
      radius = w * 0.44f,
      center = Offset(w / 2f, h / 2f),
    )

    when (category) {
      EmptyStateCategory.GALLERY, EmptyStateCategory.ALBUMS -> {
        rotate(-8f, pivot = Offset(w * 0.45f, h * 0.5f)) {
          drawRoundRect(
            color = container,
            topLeft = Offset(w * 0.22f, h * 0.24f),
            size = Size(w * 0.46f, h * 0.54f),
            cornerRadius = CornerRadius(22f, 22f),
          )
        }
        rotate(7f, pivot = Offset(w * 0.56f, h * 0.52f)) {
          drawRoundRect(
            color = primary.copy(alpha = 0.22f),
            topLeft = Offset(w * 0.34f, h * 0.26f),
            size = Size(w * 0.46f, h * 0.54f),
            cornerRadius = CornerRadius(22f, 22f),
          )
          drawRoundRect(
            color = primary,
            topLeft = Offset(w * 0.34f, h * 0.26f),
            size = Size(w * 0.46f, h * 0.54f),
            cornerRadius = CornerRadius(22f, 22f),
            style = Stroke(width = 4f),
          )
        }
      }
      EmptyStateCategory.SEARCH -> {
        drawCircle(
          color = primary,
          radius = w * 0.2f,
          center = Offset(w * 0.45f, h * 0.45f),
          style = Stroke(width = 8f),
        )
        drawLine(
          color = primary,
          start = Offset(w * 0.59f, h * 0.59f),
          end = Offset(w * 0.76f, h * 0.76f),
          strokeWidth = 10f,
        )
      }
      EmptyStateCategory.FAVORITES -> {
        drawCircle(
          color = primary.copy(alpha = 0.22f),
          radius = w * 0.26f,
          center = Offset(w * 0.5f, h * 0.5f),
        )
        drawCircle(
          color = primary,
          radius = w * 0.14f,
          center = Offset(w * 0.5f, h * 0.5f),
        )
      }
      EmptyStateCategory.RECENTLY_VIEWED -> {
        drawCircle(
          color = primary,
          radius = w * 0.24f,
          center = Offset(w / 2f, h / 2f),
          style = Stroke(width = 6f),
        )
        drawLine(
          color = primary,
          start = Offset(w / 2f, h / 2f),
          end = Offset(w / 2f, h * 0.34f),
          strokeWidth = 6f,
        )
        drawLine(
          color = primary,
          start = Offset(w / 2f, h / 2f),
          end = Offset(w * 0.62f, h / 2f),
          strokeWidth = 6f,
        )
      }
      EmptyStateCategory.PRIVATE_VAULT -> {
        drawRoundRect(
          color = primary.copy(alpha = 0.2f),
          topLeft = Offset(w * 0.28f, h * 0.44f),
          size = Size(w * 0.44f, h * 0.34f),
          cornerRadius = CornerRadius(24f, 24f),
        )
        drawRoundRect(
          color = primary,
          topLeft = Offset(w * 0.28f, h * 0.44f),
          size = Size(w * 0.44f, h * 0.34f),
          cornerRadius = CornerRadius(24f, 24f),
          style = Stroke(width = 5f),
        )
        drawArc(
          color = outline,
          startAngle = 180f,
          sweepAngle = 180f,
          useCenter = false,
          topLeft = Offset(w * 0.36f, h * 0.24f),
          size = Size(w * 0.28f, h * 0.36f),
          style = Stroke(width = 7f),
        )
      }
    }
  }
}

private data class Quad(
  val first: String,
  val second: String,
  val third: String,
  val fourth: String,
)
