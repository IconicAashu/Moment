import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kThemeModeKey = 'moment_theme_mode';
const _kAmoledDarkKey = 'moment_amoled_dark';
const _kReduceMotionKey = 'moment_reduce_motion';
const _kGridColumnsKey = 'moment_grid_columns';
const _kHapticFeedbackKey = 'moment_haptic_feedback';
const _kMemoriesEnabledKey = 'moment_memories_enabled';

/// Offline preference provider for ThemeMode (System, Light, Dark).
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kThemeModeKey);
      if (saved == null) return;
      for (final mode in ThemeMode.values) {
        if (mode.name == saved) {
          state = mode;
          break;
        }
      }
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModeKey, mode.name);
    } catch (_) {}
  }
}

/// Offline preference provider for True AMOLED Dark Mode (#000000 vs #161514).
final amoledDarkProvider = NotifierProvider<AmoledDarkNotifier, bool>(
  AmoledDarkNotifier.new,
);

class AmoledDarkNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_kAmoledDarkKey);
      if (saved != null) {
        state = saved;
      }
    } catch (_) {}
  }

  Future<void> setAmoled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAmoledDarkKey, enabled);
    } catch (_) {}
  }
}

/// Offline preference provider for Reduce Motion override.
final reduceMotionOverrideProvider = NotifierProvider<ReduceMotionNotifier, bool?>(
  ReduceMotionNotifier.new,
);

class ReduceMotionNotifier extends Notifier<bool?> {
  @override
  bool? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_kReduceMotionKey)) {
        state = prefs.getBool(_kReduceMotionKey);
      }
    } catch (_) {}
  }

  Future<void> setOverride(bool? override) async {
    state = override;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (override == null) {
        await prefs.remove(_kReduceMotionKey);
      } else {
        await prefs.setBool(_kReduceMotionKey, override);
      }
    } catch (_) {}
  }
}

/// Offline preference provider for Photos grid column density (3 or 4).
final gridDensityProvider = NotifierProvider<GridDensityNotifier, int>(
  GridDensityNotifier.new,
);

class GridDensityNotifier extends Notifier<int> {
  @override
  int build() {
    _load();
    return 3;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_kGridColumnsKey);
      if (saved == 3 || saved == 4) {
        state = saved!;
      }
    } catch (_) {}
  }

  Future<void> setColumns(int columns) async {
    final normalized = columns == 4 ? 4 : 3;
    state = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kGridColumnsKey, normalized);
    } catch (_) {}
  }
}

/// Offline preference provider for tactile haptic feedback.
final hapticFeedbackProvider = NotifierProvider<HapticFeedbackNotifier, bool>(
  HapticFeedbackNotifier.new,
);

class HapticFeedbackNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_kHapticFeedbackKey);
      if (saved != null) {
        state = saved;
      }
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kHapticFeedbackKey, enabled);
    } catch (_) {}
  }
}

/// Offline privacy preference for Memories (On This Day).
final memoriesEnabledProvider =
    NotifierProvider<MemoriesEnabledNotifier, bool>(
  MemoriesEnabledNotifier.new,
);

class MemoriesEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_kMemoriesEnabledKey);
      if (saved != null && ref.mounted) {
        state = saved;
      }
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMemoriesEnabledKey, enabled);
    } catch (_) {}
  }
}
