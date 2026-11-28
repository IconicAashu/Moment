package com.example.ui.components

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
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
import androidx.compose.material.icons.filled.Explore
import androidx.compose.material.icons.filled.PhotoLibrary
import androidx.compose.material.icons.filled.PhotoAlbum
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.outlined.AddPhotoAlternate
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.Explore
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.PhotoAlbum
import androidx.compose.material.icons.outlined.PhotoLibrary
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.FileProvider
import coil.compose.AsyncImage
import coil.request.ImageRequest
import com.example.R
import com.example.data.model.MediaItem
import com.example.data.model.PhotoEdits
import com.example.ui.theme.LocalIsAmoledDark
import java.io.File
import java.io.FileOutputStream

fun resolveDrawableRes(drawableName: String?): Int {
  return when (drawableName) {
    "img_kyoto_gion_1795879328617" -> R.drawable.img_kyoto_gion_1795879328617
    "img_fushimi_torii_1795879327676" -> R.drawable.img_fushimi_torii_1795879327676
    "img_matcha_ceremony_1795879328412" -> R.drawable.img_matcha_ceremony_1795879328412
    "img_bamboo_grove_1795879328914" -> R.drawable.img_bamboo_grove_1795879328914
    else -> R.drawable.img_kyoto_gion_1795879328617
  }
}

@Composable
fun MomentMediaImage(
  item: MediaItem,
  contentDescription: String?,
  modifier: Modifier = Modifier,
  contentScale: ContentScale = ContentScale.Crop,
  editsOverride: PhotoEdits? = null,
  applyEdits: Boolean = true,
) {
  val edits = editsOverride ?: item.edits
  val colorFilter =
    if (applyEdits && edits.hasChanges()) {
      ColorFilter.colorMatrix(edits.toColorMatrix())
    } else {
      null
    }

  val transformModifier =
    if (applyEdits) {
      modifier.graphicsLayer {
        rotationZ = edits.rotationDegrees.toFloat()
        scaleX = if (edits.flipHorizontal) -1f else 1f
        scaleY = if (edits.flipVertical) -1f else 1f
      }
    } else {
      modifier
    }

  if (!item.uriString.isNullOrBlank()) {
    val context = LocalContext.current
    AsyncImage(
      model =
        ImageRequest.Builder(context)
          .data(Uri.parse(item.uriString))
          .crossfade(true)
          .build(),
      contentDescription = contentDescription,
      contentScale = contentScale,
      colorFilter = colorFilter,
      modifier = transformModifier,
    )
  } else {
    Image(
      painter = painterResource(id = resolveDrawableRes(item.drawableName)),
      contentDescription = contentDescription,
      contentScale = contentScale,
      colorFilter = colorFilter,
      modifier = transformModifier,
    )
  }
}

@Composable
fun MomentDrawableOrUriImage(
  drawableName: String?,
  uriString: String?,
  contentDescription: String?,
  modifier: Modifier = Modifier,
  contentScale: ContentScale = ContentScale.Crop,
) {
  if (!uriString.isNullOrBlank()) {
    val context = LocalContext.current
    AsyncImage(
      model = ImageRequest.Builder(context).data(Uri.parse(uriString)).crossfade(true).build(),
      contentDescription = contentDescription,
      contentScale = contentScale,
      modifier = modifier,
    )
  } else {
    Image(
      painter = painterResource(id = resolveDrawableRes(drawableName)),
      contentDescription = contentDescription,
      contentScale = contentScale,
      modifier = modifier,
    )
  }
}

@Composable
fun MomentBrandTopBar(
  onSearchClick: () -> Unit,
  onSettingsClick: () -> Unit,
  onAddMediaClick: (() -> Unit)? = null,
  onToggleThemeClick: (() -> Unit)? = null,
  modifier: Modifier = Modifier,
) {
  val isDark = LocalIsAmoledDark.current
  Row(
    modifier =
      modifier
        .fillMaxWidth()
        .statusBarsPadding()
        .padding(horizontal = 20.dp, vertical = 14.dp),
    verticalAlignment = Alignment.CenterVertically,
    horizontalArrangement = Arrangement.SpaceBetween,
  ) {
    Row(verticalAlignment = Alignment.CenterVertically) {
      Box(
        modifier =
          Modifier
            .size(34.dp)
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.primary),
        contentAlignment = Alignment.Center,
      ) {
        Image(
          painter = painterResource(id = R.drawable.ic_moment_aperture),
          contentDescription = null,
          contentScale = ContentScale.Crop,
          modifier = Modifier.size(34.dp).clip(CircleShape),
        )
      }
      Spacer(modifier = Modifier.width(10.dp))
      Text(
        text = "MOMENT",
        style = MaterialTheme.typography.titleLarge.copy(
          fontWeight = FontWeight.ExtraBold,
          letterSpacing = (-0.5).sp,
        ),
        color = MaterialTheme.colorScheme.onSurface,
      )
    }

    Row(
      verticalAlignment = Alignment.CenterVertically,
      horizontalArrangement = Arrangement.spacedBy(6.dp),
    ) {
      if (onAddMediaClick != null) {
        IconButton(
          onClick = onAddMediaClick,
          modifier = Modifier.size(48.dp).testTag("top_bar_import_button"),
        ) {
          Icon(
            imageVector = Icons.Outlined.AddPhotoAlternate,
            contentDescription = "Import media",
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
          )
        }
      }

      if (onToggleThemeClick != null) {
        IconButton(
          onClick = onToggleThemeClick,
          modifier = Modifier.size(48.dp).testTag("top_bar_theme_button"),
        ) {
          Icon(
            imageVector = if (isDark) Icons.Outlined.LightMode else Icons.Outlined.DarkMode,
            contentDescription = "Toggle theme mode",
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
          )
        }
      }

      IconButton(
        onClick = onSearchClick,
        modifier = Modifier.size(48.dp).testTag("top_bar_search_button"),
      ) {
        Icon(
          imageVector = Icons.Outlined.Search,
          contentDescription = "Search moments",
          tint = MaterialTheme.colorScheme.onSurface,
        )
      }

      Box(
        modifier =
          Modifier
            .size(40.dp)
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.primary)
            .border(
              1.5.dp,
              MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.5f),
              CircleShape,
            )
            .clickable(onClick = onSettingsClick)
            .testTag("top_bar_profile_avatar"),
        contentAlignment = Alignment.Center,
      ) {
        Text(
          text = "M",
          style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
          color = MaterialTheme.colorScheme.onPrimary,
        )
      }
    }
  }
}

enum class MainNavTab(val label: String) {
  PHOTOS("Photos"),
  ALBUMS("Albums"),
  EXPLORE("Explore"),
  SEARCH("Search"),
}

@Composable
fun MomentFloatingBottomBar(
  selectedTab: MainNavTab,
  onSelectTab: (MainNavTab) -> Unit,
  modifier: Modifier = Modifier,
) {
  val isDark = LocalIsAmoledDark.current
  Box(
    modifier =
      modifier
        .fillMaxWidth()
        .navigationBarsPadding()
        .padding(horizontal = 20.dp, vertical = 14.dp),
    contentAlignment = Alignment.Center,
  ) {
    Surface(
      shape = RoundedCornerShape(9999.dp),
      color =
        if (isDark) Color(0xFF161514).copy(alpha = 0.94f)
        else MaterialTheme.colorScheme.surfaceContainerLowest.copy(alpha = 0.94f),
      tonalElevation = 8.dp,
      modifier =
        Modifier
          .shadow(
            elevation = if (isDark) 20.dp else 14.dp,
            shape = RoundedCornerShape(9999.dp),
            ambientColor = Color.Black.copy(alpha = 0.2f),
            spotColor = Color.Black.copy(alpha = 0.2f),
          )
          .border(
            width = 1.dp,
            color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = if (isDark) 0.45f else 0.55f),
            shape = RoundedCornerShape(9999.dp),
          ),
    ) {
      Row(
        modifier = Modifier.padding(horizontal = 8.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        verticalAlignment = Alignment.CenterVertically,
      ) {
        MainNavTab.entries.forEach { tab ->
          val active = tab == selectedTab
          val bgColor by animateColorAsState(
            targetValue = if (active) MaterialTheme.colorScheme.primary else Color.Transparent,
            label = "navPillBg",
          )
          val contentColor by animateColorAsState(
            targetValue =
              if (active) MaterialTheme.colorScheme.onPrimary
              else MaterialTheme.colorScheme.onSurfaceVariant,
            label = "navPillFg",
          )
          val icon =
            when (tab) {
              MainNavTab.PHOTOS -> if (active) Icons.Filled.PhotoLibrary else Icons.Outlined.PhotoLibrary
              MainNavTab.ALBUMS -> if (active) Icons.Filled.PhotoAlbum else Icons.Outlined.PhotoAlbum
              MainNavTab.EXPLORE -> if (active) Icons.Filled.Explore else Icons.Outlined.Explore
              MainNavTab.SEARCH -> if (active) Icons.Filled.Search else Icons.Outlined.Search
            }

          Row(
            modifier =
              Modifier
                .clip(RoundedCornerShape(9999.dp))
                .background(bgColor)
                .clickable { onSelectTab(tab) }
                .padding(horizontal = if (active) 16.dp else 12.dp, vertical = 10.dp)
                .testTag("bottom_nav_${tab.name.lowercase()}"),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.Center,
          ) {
            Icon(
              imageVector = icon,
              contentDescription = tab.label,
              tint = contentColor,
              modifier = Modifier.size(20.dp),
            )
            if (active) {
              Spacer(modifier = Modifier.width(6.dp))
              Text(
                text = tab.label,
                style = MaterialTheme.typography.labelMedium.copy(fontWeight = FontWeight.Bold),
                color = contentColor,
                maxLines = 1,
              )
            }
          }
        }
      }
    }
  }
}

@Composable
fun MomentNavigationRail(
  selectedTab: MainNavTab,
  onSelectTab: (MainNavTab) -> Unit,
  modifier: Modifier = Modifier,
) {
  NavigationRail(
    modifier = modifier,
    containerColor = MaterialTheme.colorScheme.surfaceContainerLow,
  ) {
    Spacer(modifier = Modifier.height(16.dp))
    MainNavTab.entries.forEach { tab ->
      val active = tab == selectedTab
      val icon =
        when (tab) {
          MainNavTab.PHOTOS -> if (active) Icons.Filled.PhotoLibrary else Icons.Outlined.PhotoLibrary
          MainNavTab.ALBUMS -> if (active) Icons.Filled.PhotoAlbum else Icons.Outlined.PhotoAlbum
          MainNavTab.EXPLORE -> if (active) Icons.Filled.Explore else Icons.Outlined.Explore
          MainNavTab.SEARCH -> if (active) Icons.Filled.Search else Icons.Outlined.Search
        }
      NavigationRailItem(
        selected = active,
        onClick = { onSelectTab(tab) },
        icon = { Icon(imageVector = icon, contentDescription = tab.label) },
        label = { Text(tab.label, style = MaterialTheme.typography.labelSmall) },
        colors =
          NavigationRailItemDefaults.colors(
            selectedIconColor = MaterialTheme.colorScheme.onPrimary,
            indicatorColor = MaterialTheme.colorScheme.primary,
          ),
        modifier = Modifier.testTag("rail_nav_${tab.name.lowercase()}"),
      )
    }
  }
}

@Composable
fun MomentSubScreenTopBar(
  title: String,
  onBack: () -> Unit,
  backTestTag: String = "subscreen_back_button",
  trailingContent: @Composable () -> Unit = {},
) {
  Row(
    modifier =
      Modifier
        .fillMaxWidth()
        .statusBarsPadding()
        .padding(horizontal = 16.dp, vertical = 12.dp),
    verticalAlignment = Alignment.CenterVertically,
    horizontalArrangement = Arrangement.SpaceBetween,
  ) {
    Row(verticalAlignment = Alignment.CenterVertically) {
      IconButton(
        onClick = onBack,
        modifier =
          Modifier
            .size(48.dp)
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.surfaceContainerHigh)
            .testTag(backTestTag),
      ) {
        Icon(
          imageVector = Icons.AutoMirrored.Filled.ArrowBack,
          contentDescription = "Go back",
          tint = MaterialTheme.colorScheme.onSurface,
        )
      }
      Spacer(modifier = Modifier.width(12.dp))
      Text(
        text = title,
        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
        color = MaterialTheme.colorScheme.onSurface,
      )
    }
    Row(verticalAlignment = Alignment.CenterVertically) {
      trailingContent()
    }
  }
}

fun shareMediaItem(context: Context, item: MediaItem) {
  runCatching {
    val shareUri: Uri =
      if (!item.uriString.isNullOrBlank()) {
        val raw = Uri.parse(item.uriString)
        if (raw.scheme == "file") {
          val f = File(raw.path ?: "")
          FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", f)
        } else {
          raw
        }
      } else {
        val resId = resolveDrawableRes(item.drawableName)
        val bmp = BitmapFactory.decodeResource(context.resources, resId)
        val outFile = File(context.cacheDir, "share_${item.id}.jpg")
        FileOutputStream(outFile).use { bmp.compress(Bitmap.CompressFormat.JPEG, 92, it) }
        FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", outFile)
      }

    val intent =
      Intent(Intent.ACTION_SEND).apply {
        type = if (item.mediaType == com.example.data.model.MediaType.VIDEO) "video/*" else "image/*"
        putExtra(Intent.EXTRA_STREAM, shareUri)
        putExtra(Intent.EXTRA_TEXT, "${item.title} — ${item.locationName}")
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
      }
    context.startActivity(Intent.createChooser(intent, "Share ${item.title}"))
  }
}
