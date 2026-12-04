import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/media_permission_service.dart';
import '../data/media_store_repository.dart';
import '../domain/media_item.dart';
import '../domain/media_permission_status.dart';

@immutable
class MediaLibraryState {
  const MediaLibraryState({
    this.permissionStatus = MediaPermissionStatus.notDetermined,
    this.items = const [],
    this.dateGroups = const [],
    this.albums = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
  });

  final MediaPermissionStatus permissionStatus;
  final List<MediaItem> items;
  final List<MediaDateGroup> dateGroups;
  final List<MediaAlbum> albums;
  final bool isLoading;
  final bool isRefreshing;
  final String? error;

  List<MediaItem> get photos =>
      items.where((item) => !item.isVideo).toList(growable: false);

  List<MediaItem> get videos =>
      items.where((item) => item.isVideo).toList(growable: false);

  List<MediaItem> get screenshots =>
      items.where((item) => item.isScreenshot).toList(growable: false);

  MediaLibraryState copyWith({
    MediaPermissionStatus? permissionStatus,
    List<MediaItem>? items,
    List<MediaDateGroup>? dateGroups,
    List<MediaAlbum>? albums,
    bool? isLoading,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) {
    return MediaLibraryState(
      permissionStatus: permissionStatus ?? this.permissionStatus,
      items: items ?? this.items,
      dateGroups: dateGroups ?? this.dateGroups,
      albums: albums ?? this.albums,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final mediaLibraryProvider =
    NotifierProvider<MediaLibraryNotifier, MediaLibraryState>(
  MediaLibraryNotifier.new,
);

class MediaLibraryNotifier extends Notifier<MediaLibraryState> {
  StreamSubscription<void>? _mediaChangeSub;
  bool _isScanning = false;

  @override
  MediaLibraryState build() {
    final repo = ref.read(mediaStoreRepositoryProvider);
    _mediaChangeSub?.cancel();
    _mediaChangeSub = repo.onMediaChanged.listen((_) {
      if (state.permissionStatus.hasAccess) {
        refreshMedia(silent: true);
      }
    });
    ref.onDispose(() {
      _mediaChangeSub?.cancel();
    });

    Future<void>.delayed(Duration.zero, () {
      if (ref.mounted) {
        initialize();
      }
    });
    return const MediaLibraryState(isLoading: true);
  }

  Future<void> initialize() async {
    final permissions = ref.read(mediaPermissionServiceProvider);
    final status = await permissions.checkPermission();
    if (!ref.mounted) return;

    state = state.copyWith(permissionStatus: status, clearError: true);
    if (status.hasAccess) {
      await _loadFromMediaStore(showSpinner: true);
    } else {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> requestPermission() async {
    final permissions = ref.read(mediaPermissionServiceProvider);
    final status = await permissions.requestPermission();
    if (!ref.mounted) return;

    state = state.copyWith(permissionStatus: status, clearError: true);
    if (status.hasAccess) {
      await _loadFromMediaStore(showSpinner: true);
    }
  }

  Future<void> openAppSettings() async {
    final permissions = ref.read(mediaPermissionServiceProvider);
    await permissions.openAppSettings();
  }

  Future<void> onAppResumed() async {
    final permissions = ref.read(mediaPermissionServiceProvider);
    final status = await permissions.checkPermission();
    if (!ref.mounted) return;

    final previous = state.permissionStatus;
    state = state.copyWith(permissionStatus: status);
    if (status.hasAccess && (!previous.hasAccess || state.items.isEmpty)) {
      await _loadFromMediaStore(showSpinner: !previous.hasAccess);
    }
  }

  Future<void> refreshMedia({bool silent = false}) async {
    if (!state.permissionStatus.hasAccess) {
      await initialize();
      return;
    }
    await _loadFromMediaStore(showSpinner: !silent);
  }

  Future<void> _loadFromMediaStore({required bool showSpinner}) async {
    if (_isScanning) return;
    _isScanning = true;
    if (showSpinner && state.items.isEmpty) {
      state = state.copyWith(isLoading: true, clearError: true);
    } else {
      state = state.copyWith(isRefreshing: true, clearError: true);
    }

    try {
      final repo = ref.read(mediaStoreRepositoryProvider);
      final items = await repo.scanMedia();
      if (!ref.mounted) return;

      final computed = items.length > 150
          ? await compute(_buildLibraryCollections, items)
          : _buildLibraryCollections(items);
      if (!ref.mounted) return;
      state = state.copyWith(
        items: items,
        dateGroups: computed.groups,
        albums: computed.albums,
        isLoading: false,
        isRefreshing: false,
        clearError: true,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: e.toString(),
      );
    } finally {
      _isScanning = false;
    }
  }
}

({List<MediaDateGroup> groups, List<MediaAlbum> albums}) _buildLibraryCollections(
  List<MediaItem> items,
) {
  return (
    groups: groupMediaByDate(items),
    albums: buildAlbumsFromMedia(items),
  );
}
