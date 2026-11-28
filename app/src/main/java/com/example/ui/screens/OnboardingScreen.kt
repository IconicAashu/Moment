package com.example.ui.screens

import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.Image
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.PhotoLibrary
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.outlined.ExpandMore
import androidx.compose.material3.Button
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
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
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.ui.theme.MomentSuccessEmerald

@Composable
fun OnboardingScreen(
  photoCount: Int,
  videoCount: Int,
  albumCount: Int,
  onImportPickedUris: (List<Uri>) -> Unit,
  onContinueToGallery: () -> Unit,
) {
  BackHandler(onBack = onContinueToGallery)

  // Step 1: Welcome, Step 2: Photo Access, Step 3: Denied / Guide, Step 4: Ready
  var step by remember { mutableIntStateOf(1) }
  var showGuideExpanded by remember { mutableStateOf(true) }

  val pickerLauncher =
    rememberLauncherForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(12)) { uris ->
      if (uris.isNotEmpty()) {
        onImportPickedUris(uris)
      }
      step = 4
    }

  Column(
    modifier =
      Modifier
        .fillMaxSize()
        .background(MaterialTheme.colorScheme.background)
        .statusBarsPadding()
        .navigationBarsPadding()
        .verticalScroll(rememberScrollState())
        .padding(horizontal = 24.dp, vertical = 18.dp),
    verticalArrangement = Arrangement.SpaceBetween,
  ) {
    // Top Progress Dots & Skip
    Row(
      modifier = Modifier.fillMaxWidth(),
      horizontalArrangement = Arrangement.SpaceBetween,
      verticalAlignment = Alignment.CenterVertically,
    ) {
      Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        (1..4).forEach { idx ->
          Box(
            modifier =
              Modifier
                .width(if (idx == step) 26.dp else 8.dp)
                .height(8.dp)
                .clip(RoundedCornerShape(9999.dp))
                .background(
                  if (idx <= step) MaterialTheme.colorScheme.primary
                  else MaterialTheme.colorScheme.surfaceContainerHighest
                )
          )
        }
      }
      TextButton(onClick = onContinueToGallery) {
        Text("Skip")
      }
    }

    Spacer(modifier = Modifier.height(16.dp))

    when (step) {
      1 -> {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
          Box(
            modifier =
              Modifier
                .fillMaxWidth()
                .height(270.dp)
                .clip(RoundedCornerShape(26.dp)),
          ) {
            Image(
              painter = painterResource(id = R.drawable.img_kyoto_gion_1795879328617),
              contentDescription = "MOMENT editorial preview",
              contentScale = ContentScale.Crop,
              modifier = Modifier.fillMaxSize(),
            )
            Box(
              modifier =
                Modifier
                  .fillMaxSize()
                  .background(
                    Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.65f)))
                  )
            )
            Surface(
              shape = RoundedCornerShape(9999.dp),
              color = MaterialTheme.colorScheme.primary,
              modifier = Modifier.align(Alignment.TopStart).padding(16.dp),
            ) {
              Text(
                text = "100% ON-DEVICE",
                style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
                color = MaterialTheme.colorScheme.onPrimary,
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 5.dp),
              )
            }
            Column(modifier = Modifier.align(Alignment.BottomStart).padding(18.dp)) {
              Text(
                text = "Welcome to MOMENT",
                style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.ExtraBold),
                color = Color.White,
              )
              Text(
                text = "A quiet, editorial home for your photos, films, and private archive.",
                style = MaterialTheme.typography.bodySmall,
                color = Color.White.copy(alpha = 0.85f),
              )
            }
          }

          Spacer(modifier = Modifier.height(22.dp))
          FeaturePillRow(Icons.Filled.Shield, "Zero Cloud Uploads", "Your library never leaves your device.")
          Spacer(modifier = Modifier.height(10.dp))
          FeaturePillRow(Icons.Filled.Lock, "Encrypted Private Vault", "Protect sensitive albums behind a local PIN.")
        }

        Spacer(modifier = Modifier.height(24.dp))
        Button(
          onClick = { step = 2 },
          shape = RoundedCornerShape(9999.dp),
          modifier = Modifier.fillMaxWidth().height(54.dp).testTag("onboarding_get_started_btn"),
        ) {
          Text("Get Started", style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold))
        }
      }

      2 -> {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
          Box(
            modifier =
              Modifier
                .size(84.dp)
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.14f)),
            contentAlignment = Alignment.Center,
          ) {
            Icon(
              imageVector = Icons.Filled.PhotoLibrary,
              contentDescription = null,
              tint = MaterialTheme.colorScheme.primary,
              modifier = Modifier.size(40.dp),
            )
          }
          Spacer(modifier = Modifier.height(18.dp))
          Text(
            text = "Private Media Selection",
            style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold),
            textAlign = TextAlign.Center,
          )
          Spacer(modifier = Modifier.height(8.dp))
          Text(
            text =
              "MOMENT uses Android's zero-permission Photo Picker so you choose exactly which photos and videos to curate—no broad storage access required.",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
          )
        }

        Spacer(modifier = Modifier.height(24.dp))
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
          Button(
            onClick = {
              pickerLauncher.launch(
                PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo)
              )
            },
            shape = RoundedCornerShape(9999.dp),
            modifier = Modifier.fillMaxWidth().height(54.dp).testTag("onboarding_select_media_btn"),
          ) {
            Text("Select Photos & Videos", style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold))
          }
          FilledTonalButton(
            onClick = { step = 4 },
            shape = RoundedCornerShape(9999.dp),
            modifier = Modifier.fillMaxWidth().height(50.dp),
          ) {
            Text("Use Curated Sample Library")
          }
          TextButton(
            onClick = { step = 3 },
            modifier = Modifier.fillMaxWidth(),
          ) {
            Text("Need help with media access?")
          }
        }
      }

      3 -> {
        Column {
          Text(
            text = "Media Access Guide",
            style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold),
          )
          Spacer(modifier = Modifier.height(8.dp))
          Text(
            text = "If no photos appeared in the picker, follow these quick steps:",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
          )
          Spacer(modifier = Modifier.height(16.dp))

          Surface(
            shape = RoundedCornerShape(18.dp),
            color = MaterialTheme.colorScheme.surfaceContainerLow,
            modifier = Modifier.fillMaxWidth().clickable { showGuideExpanded = !showGuideExpanded },
          ) {
            Column(modifier = Modifier.padding(16.dp)) {
              Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
              ) {
                Text("How to Import Photos", style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold))
                Icon(Icons.Outlined.ExpandMore, contentDescription = null)
              }
              AnimatedVisibility(visible = showGuideExpanded) {
                Column(modifier = Modifier.padding(top = 10.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                  Text("1. Tap Try Photo Picker below.", style = MaterialTheme.typography.bodySmall)
                  Text("2. Select one or more photos from Albums or Cloud Picker.", style = MaterialTheme.typography.bodySmall)
                  Text("3. Tap Add to copy selected moments safely into MOMENT.", style = MaterialTheme.typography.bodySmall)
                }
              }
            }
          }
        }

        Spacer(modifier = Modifier.height(24.dp))
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
          Button(
            onClick = {
              pickerLauncher.launch(
                PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo)
              )
            },
            shape = RoundedCornerShape(9999.dp),
            modifier = Modifier.fillMaxWidth().height(52.dp),
          ) {
            Text("Try Photo Picker")
          }
          TextButton(
            onClick = { step = 4 },
            modifier = Modifier.fillMaxWidth(),
          ) {
            Text("Skip to Ready")
          }
        }
      }

      else -> {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
          Box(
            modifier =
              Modifier
                .size(84.dp)
                .clip(CircleShape)
                .background(MomentSuccessEmerald.copy(alpha = 0.16f)),
            contentAlignment = Alignment.Center,
          ) {
            Icon(
              imageVector = Icons.Filled.CheckCircle,
              contentDescription = null,
              tint = MomentSuccessEmerald,
              modifier = Modifier.size(44.dp),
            )
          }
          Spacer(modifier = Modifier.height(16.dp))
          Text(
            text = "Your Gallery Is Ready",
            style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold),
            textAlign = TextAlign.Center,
          )
          Spacer(modifier = Modifier.height(6.dp))
          Text(
            text = "Everything is indexed privately on your device.",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
          )
          Spacer(modifier = Modifier.height(22.dp))
          Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
          ) {
            OnboardingStatCard("$photoCount", "Photos", Modifier.weight(1f))
            OnboardingStatCard("$videoCount", "Videos", Modifier.weight(1f))
            OnboardingStatCard("$albumCount", "Albums", Modifier.weight(1f))
          }
        }

        Spacer(modifier = Modifier.height(28.dp))
        Button(
          onClick = onContinueToGallery,
          shape = RoundedCornerShape(9999.dp),
          modifier = Modifier.fillMaxWidth().height(54.dp).testTag("onboarding_continue_btn"),
        ) {
          Text(
            text = "Continue to Gallery",
            style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
          )
        }
      }
    }
  }
}

@Composable
private fun FeaturePillRow(
  icon: androidx.compose.ui.graphics.vector.ImageVector,
  title: String,
  subtitle: String,
) {
  Surface(
    shape = RoundedCornerShape(16.dp),
    color = MaterialTheme.colorScheme.surfaceContainerLow,
    modifier = Modifier.fillMaxWidth(),
  ) {
    Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
      Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
      Spacer(modifier = Modifier.width(12.dp))
      Column {
        Text(title, style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.Bold))
        Text(subtitle, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
      }
    }
  }
}

@Composable
private fun OnboardingStatCard(value: String, label: String, modifier: Modifier = Modifier) {
  Surface(
    shape = RoundedCornerShape(18.dp),
    color = MaterialTheme.colorScheme.surfaceContainerLow,
    modifier = modifier,
  ) {
    Column(
      modifier = Modifier.padding(vertical = 16.dp),
      horizontalAlignment = Alignment.CenterHorizontally,
    ) {
      Text(
        text = value,
        style = MaterialTheme.typography.headlineSmall.copy(fontWeight = FontWeight.ExtraBold),
        color = MaterialTheme.colorScheme.primary,
      )
      Text(
        text = label,
        style = MaterialTheme.typography.labelMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
      )
    }
  }
}
