package com.example.data.local

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.data.model.SortOrder
import com.example.data.model.ThemeMode
import java.security.MessageDigest
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

private val Context.momentDataStore: DataStore<Preferences> by preferencesDataStore(name = "moment_prefs")

data class UserSettings(
  val themeMode: ThemeMode = ThemeMode.LIGHT,
  val gridColumns: Int = 3,
  val dynamicColor: Boolean = false,
  val animationsEnabled: Boolean = true,
  val sortOrder: SortOrder = SortOrder.NEWEST_FIRST,
  val autoPlayMuted: Boolean = true,
  val showHiddenMedia: Boolean = false,
  val autoAlbumGrouping: Boolean = true,
  val vaultPinHash: String = sha256("1234"),
  val isCustomPinConfigured: Boolean = false,
  val biometricEnabled: Boolean = true,
  val hideSensitiveAlbums: Boolean = true,
  val autoPurgeDays: Int = 30,
  val onboardingCompleted: Boolean = false,
  val recentSearches: List<String> = listOf("Kyoto", "RAW", "Lanterns", "Matcha"),
  val recentlyViewedIds: List<String> = listOf("m_gion_golden", "m_torii_sunset"),
)

fun sha256(input: String): String {
  val bytes = MessageDigest.getInstance("SHA-256").digest(input.toByteArray())
  return bytes.joinToString("") { "%02x".format(it) }
}

class MomentPreferences(private val context: Context) {

  private object Keys {
    val THEME_MODE = stringPreferencesKey("theme_mode")
    val GRID_COLUMNS = intPreferencesKey("grid_columns")
    val DYNAMIC_COLOR = booleanPreferencesKey("dynamic_color")
    val ANIMATIONS_ENABLED = booleanPreferencesKey("animations_enabled")
    val SORT_ORDER = stringPreferencesKey("sort_order")
    val AUTO_PLAY_MUTED = booleanPreferencesKey("auto_play_muted")
    val SHOW_HIDDEN_MEDIA = booleanPreferencesKey("show_hidden_media")
    val AUTO_ALBUM_GROUPING = booleanPreferencesKey("auto_album_grouping")
    val VAULT_PIN_HASH = stringPreferencesKey("vault_pin_hash")
    val CUSTOM_PIN_CONFIGURED = booleanPreferencesKey("custom_pin_configured")
    val BIOMETRIC_ENABLED = booleanPreferencesKey("biometric_enabled")
    val HIDE_SENSITIVE_ALBUMS = booleanPreferencesKey("hide_sensitive_albums")
    val AUTO_PURGE_DAYS = intPreferencesKey("auto_purge_days")
    val ONBOARDING_COMPLETED = booleanPreferencesKey("onboarding_completed")
    val RECENT_SEARCHES = stringPreferencesKey("recent_searches")
    val RECENTLY_VIEWED_IDS = stringPreferencesKey("recently_viewed_ids")
  }

  val settingsFlow: Flow<UserSettings> =
    context.momentDataStore.data.map { prefs ->
      UserSettings(
        themeMode =
          prefs[Keys.THEME_MODE]?.let { runCatching { ThemeMode.valueOf(it) }.getOrNull() }
            ?: ThemeMode.LIGHT,
        gridColumns = (prefs[Keys.GRID_COLUMNS] ?: 3).coerceIn(2, 4),
        dynamicColor = prefs[Keys.DYNAMIC_COLOR] ?: false,
        animationsEnabled = prefs[Keys.ANIMATIONS_ENABLED] ?: true,
        sortOrder =
          prefs[Keys.SORT_ORDER]?.let { runCatching { SortOrder.valueOf(it) }.getOrNull() }
            ?: SortOrder.NEWEST_FIRST,
        autoPlayMuted = prefs[Keys.AUTO_PLAY_MUTED] ?: true,
        showHiddenMedia = prefs[Keys.SHOW_HIDDEN_MEDIA] ?: false,
        autoAlbumGrouping = prefs[Keys.AUTO_ALBUM_GROUPING] ?: true,
        vaultPinHash = prefs[Keys.VAULT_PIN_HASH] ?: sha256("1234"),
        isCustomPinConfigured = prefs[Keys.CUSTOM_PIN_CONFIGURED] ?: false,
        biometricEnabled = prefs[Keys.BIOMETRIC_ENABLED] ?: true,
        hideSensitiveAlbums = prefs[Keys.HIDE_SENSITIVE_ALBUMS] ?: true,
        autoPurgeDays = prefs[Keys.AUTO_PURGE_DAYS] ?: 30,
        onboardingCompleted = prefs[Keys.ONBOARDING_COMPLETED] ?: false,
        recentSearches =
          prefs[Keys.RECENT_SEARCHES]?.split("|")?.filter { it.isNotBlank() }
            ?: listOf("Kyoto", "RAW", "Lanterns", "Matcha"),
        recentlyViewedIds =
          prefs[Keys.RECENTLY_VIEWED_IDS]?.split("|")?.filter { it.isNotBlank() }
            ?: listOf("m_gion_golden", "m_torii_sunset"),
      )
    }

  suspend fun setThemeMode(mode: ThemeMode) {
    context.momentDataStore.edit { it[Keys.THEME_MODE] = mode.name }
  }

  suspend fun setGridColumns(columns: Int) {
    context.momentDataStore.edit { it[Keys.GRID_COLUMNS] = columns.coerceIn(2, 4) }
  }

  suspend fun setDynamicColor(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.DYNAMIC_COLOR] = enabled }
  }

  suspend fun setAnimationsEnabled(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.ANIMATIONS_ENABLED] = enabled }
  }

  suspend fun setSortOrder(order: SortOrder) {
    context.momentDataStore.edit { it[Keys.SORT_ORDER] = order.name }
  }

  suspend fun setAutoPlayMuted(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.AUTO_PLAY_MUTED] = enabled }
  }

  suspend fun setShowHiddenMedia(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.SHOW_HIDDEN_MEDIA] = enabled }
  }

  suspend fun setAutoAlbumGrouping(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.AUTO_ALBUM_GROUPING] = enabled }
  }

  suspend fun setVaultPin(pin: String, biometricEnabled: Boolean) {
    context.momentDataStore.edit {
      it[Keys.VAULT_PIN_HASH] = sha256(pin)
      it[Keys.CUSTOM_PIN_CONFIGURED] = true
      it[Keys.BIOMETRIC_ENABLED] = biometricEnabled
    }
  }

  suspend fun setBiometricEnabled(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.BIOMETRIC_ENABLED] = enabled }
  }

  suspend fun setHideSensitiveAlbums(enabled: Boolean) {
    context.momentDataStore.edit { it[Keys.HIDE_SENSITIVE_ALBUMS] = enabled }
  }

  suspend fun setAutoPurgeDays(days: Int) {
    context.momentDataStore.edit { it[Keys.AUTO_PURGE_DAYS] = days }
  }

  suspend fun setOnboardingCompleted(completed: Boolean) {
    context.momentDataStore.edit { it[Keys.ONBOARDING_COMPLETED] = completed }
  }

  suspend fun addSearchQuery(query: String) {
    val clean = query.trim()
    if (clean.isEmpty()) return
    context.momentDataStore.edit { prefs ->
      val current =
        prefs[Keys.RECENT_SEARCHES]?.split("|")?.filter { it.isNotBlank() }
          ?: listOf("Kyoto", "RAW", "Lanterns", "Matcha")
      val updated = (listOf(clean) + current.filterNot { it.equals(clean, ignoreCase = true) }).take(8)
      prefs[Keys.RECENT_SEARCHES] = updated.joinToString("|")
    }
  }

  suspend fun clearSearchHistory() {
    context.momentDataStore.edit { it[Keys.RECENT_SEARCHES] = "" }
  }

  suspend fun recordRecentlyViewed(mediaId: String) {
    context.momentDataStore.edit { prefs ->
      val current = prefs[Keys.RECENTLY_VIEWED_IDS]?.split("|")?.filter { it.isNotBlank() } ?: emptyList()
      val updated = (listOf(mediaId) + current.filterNot { it == mediaId }).take(20)
      prefs[Keys.RECENTLY_VIEWED_IDS] = updated.joinToString("|")
    }
  }
}
