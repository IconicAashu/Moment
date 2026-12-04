import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kFirstLaunchCompletedKey = 'moment_first_launch_completed';

/// Persists whether the user has completed the one-time first-launch welcome
/// screen. Returns `null` while loading, `false` on first install, and `true`
/// on all subsequent launches.
class FirstLaunchNotifier extends Notifier<bool?> {
  @override
  bool? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completed = prefs.getBool(kFirstLaunchCompletedKey) ?? false;
      if (ref.mounted) {
        state = completed;
      }
    } catch (_) {
      if (ref.mounted) {
        state = false;
      }
    }
  }

  Future<void> completeFirstLaunch() async {
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kFirstLaunchCompletedKey, true);
    } catch (_) {
      // Keep in-memory state true even if disk write fails.
    }
  }
}

final firstLaunchCompletedProvider =
    NotifierProvider<FirstLaunchNotifier, bool?>(
  FirstLaunchNotifier.new,
);
