import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/media_item.dart';
import '../domain/media_sort_filter.dart';
import 'favorites_provider.dart';
import 'media_library_provider.dart';

const _kPhotosSortKey = 'moment_photos_sort';
const _kAlbumsSortKey = 'moment_albums_sort';

final photosSortProvider = NotifierProvider<PhotosSortNotifier, MediaSortOption>(
  PhotosSortNotifier.new,
);

class PhotosSortNotifier extends Notifier<MediaSortOption> {
  @override
  MediaSortOption build() {
    _load();
    return MediaSortOption.newestFirst;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kPhotosSortKey);
      if (saved == null || !ref.mounted) return;
      for (final opt in MediaSortOption.values) {
        if (opt.name == saved) {
          state = opt;
          break;
        }
      }
    } catch (_) {}
  }

  Future<void> setSort(MediaSortOption option) async {
    state = option;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPhotosSortKey, option.name);
    } catch (_) {}
  }
}

final photosFilterProvider =
    NotifierProvider<PhotosFilterNotifier, MediaFilterConfig>(
  PhotosFilterNotifier.new,
);

class PhotosFilterNotifier extends Notifier<MediaFilterConfig> {
  @override
  MediaFilterConfig build() => const MediaFilterConfig();

  void setFilterType(MediaFilterType type) {
    state = state.copyWith(filterType: type);
  }

  void setDateRange(DateTimeRange? range) {
    state = range == null
        ? state.copyWith(clearDateRange: true)
        : state.copyWith(dateRange: range);
  }

  void reset() {
    state = const MediaFilterConfig();
  }
}

final albumsSortProvider = NotifierProvider<AlbumsSortNotifier, AlbumSortOption>(
  AlbumsSortNotifier.new,
);

class AlbumsSortNotifier extends Notifier<AlbumSortOption> {
  @override
  AlbumSortOption build() {
    _load();
    return AlbumSortOption.mostItems;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kAlbumsSortKey);
      if (saved == null || !ref.mounted) return;
      for (final opt in AlbumSortOption.values) {
        if (opt.name == saved) {
          state = opt;
          break;
        }
      }
    } catch (_) {}
  }

  Future<void> setSort(AlbumSortOption option) async {
    state = option;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAlbumsSortKey, option.name);
    } catch (_) {}
  }
}

/// Memoized local filter + sort pipeline over MediaLibraryState.
final filteredSortedPhotosProvider = Provider<List<MediaItem>>((ref) {
  final items = ref.watch(mediaLibraryProvider.select((s) => s.items));
  final sort = ref.watch(photosSortProvider);
  final filter = ref.watch(photosFilterProvider);
  final favorites = ref.watch(favoritesProvider);

  final filtered = applyMediaFilter(items, filter, favorites);
  return applyMediaSort(filtered, sort);
});
