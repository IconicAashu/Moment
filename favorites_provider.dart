import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kFavoritesKey = 'moment_favorites_uris';

/// Local persistent store for favorited photos and videos (by contentUri).
final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);

class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    _load();
    return const <String>{};
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_kFavoritesKey);
      if (saved != null && ref.mounted) {
        state = saved.toSet();
      }
    } catch (_) {}
  }

  bool isFavorite(String contentUri) => state.contains(contentUri);

  Future<void> toggleFavorite(String contentUri) async {
    final next = Set<String>.from(state);
    if (!next.add(contentUri)) {
      next.remove(contentUri);
    }
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kFavoritesKey, next.toList(growable: false));
    } catch (_) {}
  }
}
