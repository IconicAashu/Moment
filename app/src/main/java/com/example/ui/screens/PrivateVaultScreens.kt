package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.animateColorAsState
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.outlined.Backspace
import androidx.compose.material.icons.filled.Fingerprint
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.LockOpen
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.Key
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.model.MediaItem
import com.example.ui.components.MomentMediaImage
import com.example.ui.components.MomentSubScreenTopBar
import com.example.ui.theme.MomentSuccessEmerald
import com.example.ui.theme.MomentTerracottaWarm

@Composable
fun PrivateVaultLockScreen(
  vaultMedia: List<MediaItem>,
  biometricEnabled: Boolean,
  isCustomPinConfigured: Boolean,
  verifyPin: (String) -> Boolean,
  onBack: () -> Unit,
  onUnlockedEmptyVault: () -> Unit,
  onForgotPin: () -> Unit,
  onRestoreFromVault: (String) -> Unit,
  onMediaClick: (MediaItem) -> Unit,
) {
  var isUnlocked by remember { mutableStateOf(false) }
  var isDarkVault by remember { mutableStateOf(true) }
  var enteredPin by remember { mutableStateOf("") }
  var errorText by remember { mutableStateOf<String?>(null) }

  BackHandler {
    if (isUnlocked) isUnlocked = false else onBack()
  }

  val bgColor by animateColorAsState(
    targetValue = if (isDarkVault) Color.Black else Color(0xFFFDF8F6),
    label = "vaultBg",
  )
  val cardColor by animateColorAsState(
    targetValue = if (isDarkVault) Color(0xFF1A1917) else Color(0xFFF2EDEB),
    label = "vaultCard",
  )
  val fgColor by animateColorAsState(
    targetValue = if (isDarkVault) Color.White else Color(0xFF1C1B1A),
    label = "vaultFg",
  )

  if (isUnlocked && vaultMedia.isNotEmpty()) {
    LazyColumn(
      modifier = Modifier.fillMaxSize().background(bgColor),
      contentPadding = PaddingValues(bottom = 32.dp),
    ) {
      item {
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
              modifier = Modifier.size(48.dp).clip(CircleShape).background(cardColor),
            ) {
              Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Return to Gallery", tint = fgColor)
            }
            Spacer(modifier = Modifier.width(12.dp))
            Text(
              text = "Private Vault",
              style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold),
              color = fgColor,
            )
          }
          TextButton(onClick = { isUnlocked = false; enteredPin = "" }) {
            Icon(Icons.Filled.Lock, contentDescription = null, tint = MomentTerracottaWarm, modifier = Modifier.size(16.dp))
            Spacer(modifier = Modifier.width(4.dp))
            Text("Lock", color = MomentTerracottaWarm)
          }
        }
      }

      val rows = vaultMedia.chunked(2)
      items(rows.size) { rowIdx ->
        val row = rows[rowIdx]
        Row(
          modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
          horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
          row.forEach { item ->
            Column(modifier = Modifier.weight(1f)) {
              Box(
                modifier =
                  Modifier
                    .fillMaxWidth()
                    .aspectRatio(1f)
                    .clip(RoundedCornerShape(16.dp))
                    .clickable { onMediaClick(item) },
              ) {
                MomentMediaImage(
                  item = item,
                  contentDescription = item.title,
                  contentScale = ContentScale.Crop,
                  modifier = Modifier.fillMaxSize(),
                )
              }
              TextButton(onClick = { onRestoreFromVault(item.id) }) {
                Text("Unhide to Gallery", color = MomentTerracottaWarm, style = MaterialTheme.typography.labelSmall)
              }
            }
          }
          if (row.size == 1) Spacer(modifier = Modifier.weight(1f))
        }
      }
    }
    return
  }

  val handleUnlockAttempt = {
    when {
      verifyPin(enteredPin) -> {
        errorText = null
        if (vaultMedia.isEmpty()) onUnlockedEmptyVault() else isUnlocked = true
      }
      enteredPin.isEmpty() && biometricEnabled -> {
        errorText = null
        if (vaultMedia.isEmpty()) onUnlockedEmptyVault() else isUnlocked = true
      }
      else -> {
        errorText = "Incorrect PIN. Try again."
        enteredPin = ""
      }
    }
  }

  Column(
    modifier =
      Modifier
        .fillMaxSize()
        .background(bgColor)
        .statusBarsPadding()
        .navigationBarsPadding()
        .padding(horizontal = 20.dp, vertical = 12.dp),
    horizontalAlignment = Alignment.CenterHorizontally,
    verticalArrangement = Arrangement.SpaceBetween,
  ) {
    // Top Navigation Row
    Row(
      modifier = Modifier.fillMaxWidth(),
      horizontalArrangement = Arrangement.SpaceBetween,
      verticalAlignment = Alignment.CenterVertically,
    ) {
      IconButton(
        onClick = onBack,
        modifier =
          Modifier
            .size(48.dp)
            .clip(CircleShape)
            .background(cardColor)
            .testTag("vault_back_button"),
      ) {
        Icon(
          imageVector = Icons.AutoMirrored.Filled.ArrowBack,
          contentDescription = "Return to Gallery",
          tint = fgColor,
        )
      }

      IconButton(
        onClick = { isDarkVault = !isDarkVault },
        modifier =
          Modifier
            .size(48.dp)
            .clip(CircleShape)
            .background(cardColor)
            .testTag("vault_theme_toggle"),
      ) {
        Icon(
          imageVector = if (isDarkVault) Icons.Outlined.LightMode else Icons.Outlined.DarkMode,
          contentDescription = "Toggle Vault Theme",
          tint = fgColor,
        )
      }
    }

    // Emblem + PIN Dots
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
      Box(
        modifier =
          Modifier
            .size(72.dp)
            .clip(CircleShape)
            .background(MomentTerracottaWarm.copy(alpha = 0.16f)),
        contentAlignment = Alignment.Center,
      ) {
        Icon(
          imageVector = Icons.Filled.Lock,
          contentDescription = null,
          tint = MomentTerracottaWarm,
          modifier = Modifier.size(32.dp),
        )
      }
      Spacer(modifier = Modifier.height(14.dp))
      Text(
        text = "Private Vault",
        style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold),
        color = fgColor,
      )
      Spacer(modifier = Modifier.height(4.dp))
      Text(
        text =
          errorText
            ?: if (!isCustomPinConfigured) "Enter PIN (default 1234) or tap biometric unlock"
            else "Enter your 4-digit PIN to unlock",
        style = MaterialTheme.typography.bodySmall,
        color = if (errorText != null) MaterialTheme.colorScheme.error else fgColor.copy(alpha = 0.68f),
        textAlign = TextAlign.Center,
      )

      Spacer(modifier = Modifier.height(22.dp))

      Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
        repeat(4) { index ->
          val filled = index < enteredPin.length
          Box(
            modifier =
              Modifier
                .size(16.dp)
                .clip(CircleShape)
                .background(if (filled) MomentTerracottaWarm else Color.Transparent)
                .border(
                  width = 2.dp,
                  color = if (filled) MomentTerracottaWarm else fgColor.copy(alpha = 0.35f),
                  shape = CircleShape,
                )
          )
        }
      }
    }

    // 3x4 Keypad
    PinKeypad(
      fgColor = fgColor,
      keyBgColor = cardColor,
      showBiometric = biometricEnabled,
      onDigit = { digit ->
        errorText = null
        if (enteredPin.length < 4) {
          val next = enteredPin + digit
          enteredPin = next
          if (next.length == 4 && verifyPin(next)) {
            if (vaultMedia.isEmpty()) onUnlockedEmptyVault() else isUnlocked = true
          }
        }
      },
      onBackspace = {
        if (enteredPin.isNotEmpty()) enteredPin = enteredPin.dropLast(1)
      },
      onBiometric = {
        if (vaultMedia.isEmpty()) onUnlockedEmptyVault() else isUnlocked = true
      },
    )

    // Bottom Actions
    Column(
      modifier = Modifier.fillMaxWidth(),
      horizontalAlignment = Alignment.CenterHorizontally,
    ) {
      Button(
        onClick = handleUnlockAttempt,
        shape = RoundedCornerShape(9999.dp),
        colors =
          ButtonDefaults.buttonColors(
            containerColor = MomentTerracottaWarm,
            contentColor = Color.White,
          ),
        modifier = Modifier.fillMaxWidth().height(52.dp).testTag("btn_unlock"),
      ) {
        Icon(Icons.Filled.LockOpen, contentDescription = null, modifier = Modifier.size(18.dp))
        Spacer(modifier = Modifier.width(8.dp))
        Text("Unlock Vault", style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold))
      }

      Spacer(modifier = Modifier.height(4.dp))
      TextButton(
        onClick = onForgotPin,
        modifier = Modifier.testTag("vault_forgot_pin_btn"),
      ) {
        Text(
          text = "Forgot PIN?",
          style = MaterialTheme.typography.labelLarge,
          color = MomentTerracottaWarm,
        )
      }
    }
  }
}

@Composable
fun CreateVaultPinScreen(
  initialBiometricEnabled: Boolean,
  onBack: () -> Unit,
  onPinSaved: (pin: String, biometricEnabled: Boolean) -> Unit,
) {
  BackHandler(onBack = onBack)

  var step by remember { mutableIntStateOf(1) }
  var firstPin by remember { mutableStateOf("") }
  var confirmPin by remember { mutableStateOf("") }
  var biometricEnabled by remember { mutableStateOf(initialBiometricEnabled) }
  var errorMessage by remember { mutableStateOf<String?>(null) }

  val currentPin = if (step == 1) firstPin else confirmPin

  Column(
    modifier =
      Modifier
        .fillMaxSize()
        .background(MaterialTheme.colorScheme.background)
        .navigationBarsPadding(),
    horizontalAlignment = Alignment.CenterHorizontally,
    verticalArrangement = Arrangement.SpaceBetween,
  ) {
    MomentSubScreenTopBar(
      title = if (step == 1) "Create Vault PIN" else "Confirm Vault PIN",
      onBack = {
        if (step == 2) {
          step = 1
          confirmPin = ""
          errorMessage = null
        } else {
          onBack()
        }
      },
      backTestTag = "create_pin_back_button",
      trailingContent = {
        Surface(
          shape = RoundedCornerShape(9999.dp),
          color = MaterialTheme.colorScheme.primary.copy(alpha = 0.14f),
        ) {
          Text(
            text = "Step $step of 2",
            style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold),
            color = MaterialTheme.colorScheme.primary,
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
          )
        }
      },
    )

    Column(
      horizontalAlignment = Alignment.CenterHorizontally,
      modifier = Modifier.padding(horizontal = 24.dp),
    ) {
      Surface(
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.surfaceContainerLow,
        modifier = Modifier.fillMaxWidth(),
      ) {
        Row(
          modifier = Modifier.padding(14.dp),
          verticalAlignment = Alignment.CenterVertically,
          horizontalArrangement = Arrangement.SpaceBetween,
        ) {
          Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
            Icon(Icons.Filled.Shield, contentDescription = null, tint = MomentSuccessEmerald)
            Spacer(modifier = Modifier.width(10.dp))
            Column {
              Text("Biometric Quick Unlock", style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.SemiBold))
              Text("Use fingerprint alongside PIN", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
          }
          Switch(checked = biometricEnabled, onCheckedChange = { biometricEnabled = it })
        }
      }

      Spacer(modifier = Modifier.height(22.dp))

      Text(
        text =
          errorMessage
            ?: if (step == 1) "Choose a 4-digit PIN stored securely on-device"
            else "Re-enter your 4-digit PIN to confirm",
        style = MaterialTheme.typography.bodyMedium,
        color = if (errorMessage != null) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurfaceVariant,
        textAlign = TextAlign.Center,
      )

      Spacer(modifier = Modifier.height(18.dp))

      Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
        repeat(4) { idx ->
          val filled = idx < currentPin.length
          Box(
            modifier =
              Modifier
                .size(16.dp)
                .clip(CircleShape)
                .background(if (filled) MaterialTheme.colorScheme.primary else Color.Transparent)
                .border(
                  width = 2.dp,
                  color =
                    if (filled) MaterialTheme.colorScheme.primary
                    else MaterialTheme.colorScheme.outlineVariant,
                  shape = CircleShape,
                )
          )
        }
      }
    }

    PinKeypad(
      fgColor = MaterialTheme.colorScheme.onSurface,
      keyBgColor = MaterialTheme.colorScheme.surfaceContainerLow,
      showBiometric = false,
      onDigit = { digit ->
        errorMessage = null
        if (step == 1 && firstPin.length < 4) {
          firstPin += digit
        } else if (step == 2 && confirmPin.length < 4) {
          confirmPin += digit
        }
      },
      onBackspace = {
        if (step == 1 && firstPin.isNotEmpty()) firstPin = firstPin.dropLast(1)
        else if (step == 2 && confirmPin.isNotEmpty()) confirmPin = confirmPin.dropLast(1)
      },
      onBiometric = {},
    )

    Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 14.dp)) {
      Button(
        onClick = {
          if (step == 1) {
            if (firstPin.length == 4) {
              step = 2
              confirmPin = ""
              errorMessage = null
            } else {
              errorMessage = "Please enter 4 digits"
            }
          } else {
            if (confirmPin == firstPin) {
              onPinSaved(confirmPin, biometricEnabled)
            } else {
              errorMessage = "PINs do not match. Re-enter confirmation."
              confirmPin = ""
            }
          }
        },
        shape = RoundedCornerShape(9999.dp),
        modifier = Modifier.fillMaxWidth().height(52.dp).testTag("create_pin_continue_btn"),
      ) {
        Icon(Icons.Outlined.Key, contentDescription = null, modifier = Modifier.size(18.dp))
        Spacer(modifier = Modifier.width(8.dp))
        Text(
          text = if (step == 1) "Continue to Confirm" else "Save Vault PIN",
          style = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.Bold),
        )
      }
    }
  }
}

@Composable
private fun PinKeypad(
  fgColor: Color,
  keyBgColor: Color,
  showBiometric: Boolean,
  onDigit: (String) -> Unit,
  onBackspace: () -> Unit,
  onBiometric: () -> Unit,
) {
  val rows =
    listOf(
      listOf("1", "2", "3"),
      listOf("4", "5", "6"),
      listOf("7", "8", "9"),
      listOf("BIO", "0", "DEL"),
    )

  Column(
    verticalArrangement = Arrangement.spacedBy(12.dp),
    horizontalAlignment = Alignment.CenterHorizontally,
  ) {
    rows.forEach { row ->
      Row(horizontalArrangement = Arrangement.spacedBy(20.dp)) {
        row.forEach { key ->
          when (key) {
            "BIO" -> {
              if (showBiometric) {
                Surface(
                  onClick = onBiometric,
                  shape = CircleShape,
                  color = keyBgColor,
                  modifier = Modifier.size(68.dp).testTag("pin_key_biometric"),
                ) {
                  Box(contentAlignment = Alignment.Center) {
                    Icon(
                      imageVector = Icons.Filled.Fingerprint,
                      contentDescription = "Biometric unlock",
                      tint = MomentTerracottaWarm,
                      modifier = Modifier.size(28.dp),
                    )
                  }
                }
              } else {
                Spacer(modifier = Modifier.size(68.dp))
              }
            }
            "DEL" -> {
              Surface(
                onClick = onBackspace,
                shape = CircleShape,
                color = keyBgColor,
                modifier = Modifier.size(68.dp).testTag("pin_key_backspace"),
              ) {
                Box(contentAlignment = Alignment.Center) {
                  Icon(
                    imageVector = Icons.AutoMirrored.Outlined.Backspace,
                    contentDescription = "Backspace",
                    tint = fgColor,
                    modifier = Modifier.size(24.dp),
                  )
                }
              }
            }
            else -> {
              Surface(
                onClick = { onDigit(key) },
                shape = CircleShape,
                color = keyBgColor,
                modifier = Modifier.size(68.dp).testTag("pin_key_$key"),
              ) {
                Box(contentAlignment = Alignment.Center) {
                  Text(
                    text = key,
                    style = MaterialTheme.typography.headlineSmall.copy(
                      fontWeight = FontWeight.SemiBold,
                      fontSize = 24.sp,
                    ),
                    color = fgColor,
                  )
                }
              }
            }
          }
        }
      }
    }
  }
}
