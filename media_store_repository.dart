import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/media_item.dart';

/// Repository abstracting Android MediaStore scanning, thumbnail caching,
/// full-resolution content URI reading, and change notifications.
abstract interface class MediaStoreRepository {
  Stream<void> get onMediaChanged;
  Future<List<MediaItem>> scanMedia();
  String? getCachedThumbnailPath(MediaItem item, {int size = 360});
  Future<String?> getThumbnailPath(MediaItem item, {int size = 360});
  Future<int> getThumbnailCacheSizeBytes();
  Future<bool> clearThumbnailCache();
  void dispose();
}

class AndroidMediaStoreRepository implements MediaStoreRepository {
  AndroidMediaStoreRepository() {
    _channel.setMethodCallHandler(_handlePlatformCall);
  }

  static const MethodChannel _channel =
      MethodChannel('com.moment.moment/mediastore');
  static const int _maxMemoryPathEntries = 600;

  final StreamController<void> _changeController =
      StreamController<void>.broadcast();
  final LinkedHashMap<String, String> _thumbnailPathCache = LinkedHashMap();
  final Map<String, Future<String?>> _inFlightThumbnails = {};

  @override
  Stream<void> get onMediaChanged => _changeController.stream;

  Future<void> _handlePlatformCall(MethodCall call) async {
    if (call.method == 'onMediaStoreChanged' && !_changeController.isClosed) {
      _changeController.add(null);
    }
  }

  @override
  Future<List<MediaItem>> scanMedia() async {
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('scanMedia');
      if (raw == null || raw.isEmpty) return const [];
      if (raw.length > 250) {
        return await compute(_parseMediaList, raw);
      }
      return _parseMediaList(raw);
    } on MissingPluginException {
      return const [];
    }
  }

  String _thumbKey(MediaItem item, int size) =>
      '${item.isVideo ? 'v' : 'i'}_${item.id}_${item.dateModifiedSec}_$size';

  @override
  String? getCachedThumbnailPath(MediaItem item, {int size = 360}) {
    final key = _thumbKey(item, size);
    final cached = _thumbnailPathCache.remove(key);
    if (cached != null) {
      _thumbnailPathCache[key] = cached;
    }
    return cached;
  }

  @override
  Future<String?> getThumbnailPath(MediaItem item, {int size = 360}) {
    final key = _thumbKey(item, size);
    final cached = getCachedThumbnailPath(item, size: size);
    if (cached != null) {
      return SynchronousFuture<String?>(cached.isEmpty ? null : cached);
    }

    final existingFuture = _inFlightThumbnails[key];
    if (existingFuture != null) {
      return existingFuture;
    }

    final future = _fetchThumbnail(item, size, key);
    _inFlightThumbnails[key] = future;
    return future;
  }

  Future<String?> _fetchThumbnail(MediaItem item, int size, String key) async {
    try {
      final path = await _channel.invokeMethod<String>('getThumbnail', {
        'id': item.id,
        'isVideo': item.isVideo,
        'size': size,
        'dateModifiedSec': item.dateModifiedSec,
      });
      if (_thumbnailPathCache.length >= _maxMemoryPathEntries) {
        _thumbnailPathCache.remove(_thumbnailPathCache.keys.first);
      }
      // Cache empty sentinel for unavailable thumbnails to avoid repeated native calls
      _thumbnailPathCache[key] = path ?? '';
      return (path != null && path.isNotEmpty) ? path : null;
    } catch (_) {
      return null;
    } finally {
      _inFlightThumbnails.remove(key);
    }
  }

  @override
  Future<int> getThumbnailCacheSizeBytes() async {
    try {
      return await _channel.invokeMethod<int>('getThumbnailCacheSizeBytes') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<bool> clearThumbnailCache() async {
    _thumbnailPathCache.clear();
    _inFlightThumbnails.clear();
    PaintingBinding.instance.imageCache.clear();
    try {
      return await _channel.invokeMethod<bool>('clearThumbnailCache') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _changeController.close();
  }
}

/// Custom ImageProvider that loads original full-resolution image bytes
/// directly from an Android MediaStore `content://` URI.
@immutable
class ContentUriImage extends ImageProvider<ContentUriImage> {
  const ContentUriImage(this.contentUri);

  final String contentUri;

  static const MethodChannel _channel =
      MethodChannel('com.moment.moment/mediastore');

  @override
  Future<ContentUriImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<ContentUriImage>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    ContentUriImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
      debugLabel: key.contentUri,
    );
  }

  Future<ui.Codec> _loadAsync(
    ContentUriImage key,
    ImageDecoderCallback decode,
  ) async {
    final bytes = await _channel.invokeMethod<Uint8List>('readMediaBytes', {
      'contentUri': key.contentUri,
    });
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Unable to load image bytes for ${key.contentUri}');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContentUriImage &&
          runtimeType == other.runtimeType &&
          contentUri == other.contentUri;

  @override
  int get hashCode => contentUri.hashCode;
}

List<MediaItem> _parseMediaList(List<Object?> raw) {
  final items = <MediaItem>[];
  for (final entry in raw) {
    if (entry is Map<Object?, Object?>) {
      items.add(MediaItem.fromMap(entry));
    }
  }
  return items;
}

final mediaStoreRepositoryProvider = Provider<MediaStoreRepository>((ref) {
  final repo = AndroidMediaStoreRepository();
  ref.onDispose(repo.dispose);
  return repo;
});
