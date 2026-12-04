import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/media_info.dart';
import '../domain/media_item.dart';

class BatchMoveResult {
  const BatchMoveResult({
    required this.movedCount,
    required this.failedUris,
    this.cancelled = false,
  });

  final int movedCount;
  final List<String> failedUris;
  final bool cancelled;

  bool get hasFailures => failedUris.isNotEmpty;
}

abstract interface class MediaActionsService {
  Future<bool> shareMedia(MediaItem item);
  Future<bool> shareMultipleMedia(List<MediaItem> items);
  Future<bool> setWallpaper(MediaItem item);
  Future<MediaInfo?> getMediaInfo(MediaItem item);
  Future<bool> copyMedia(MediaItem item, {required String targetAlbum});
  Future<bool> moveMedia(MediaItem item, {required String targetAlbum});
  Future<BatchMoveResult> moveMultipleMedia(
    List<MediaItem> items, {
    required String targetAlbum,
  });
  Future<bool> renameMedia(MediaItem item, {required String newName});
  Future<bool> moveToTrash(List<MediaItem> items);
  Future<List<MediaItem>> queryTrashedMedia();
  Future<bool> restoreFromTrash(List<MediaItem> items);
  Future<bool> deletePermanently(List<MediaItem> items);
  Future<({String versionName, int versionCode})> getAppVersionInfo();
  Future<bool> launchExternalUri(String uri);
  Future<String?> saveEditedCopy({
    required MediaItem item,
    required int rotationDegrees,
    required bool flipHorizontal,
    required bool flipVertical,
    required double brightness,
    required double contrast,
    required double cropLeft,
    required double cropTop,
    required double cropWidth,
    required double cropHeight,
  });
}

class AndroidMediaActionsService implements MediaActionsService {
  static const MethodChannel _actionsChannel =
      MethodChannel('com.moment.moment/actions');
  static const MethodChannel _editorChannel =
      MethodChannel('com.moment.moment/editor');

  @override
  Future<bool> shareMedia(MediaItem item) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('shareMedia', {
            'contentUri': item.contentUri,
            'mimeType': item.mimeType,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> shareMultipleMedia(List<MediaItem> items) async {
    if (items.isEmpty) return false;
    if (items.length == 1) return shareMedia(items.first);
    final allImages = items.every((e) => !e.isVideo);
    final allVideos = items.every((e) => e.isVideo);
    final mime = allImages
        ? 'image/*'
        : (allVideos ? 'video/*' : '*/*');
    try {
      return await _actionsChannel.invokeMethod<bool>('shareMultipleMedia', {
            'contentUris': items.map((e) => e.contentUri).toList(),
            'mimeType': mime,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> setWallpaper(MediaItem item) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('setWallpaper', {
            'contentUri': item.contentUri,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<MediaInfo?> getMediaInfo(MediaItem item) async {
    try {
      final map = await _actionsChannel.invokeMethod<Map<Object?, Object?>>(
        'getMediaInfo',
        {'contentUri': item.contentUri},
      );
      if (map == null) return null;
      return MediaInfo.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> copyMedia(MediaItem item, {required String targetAlbum}) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('copyMedia', {
            'contentUri': item.contentUri,
            'targetAlbum': targetAlbum,
            'displayName': item.displayName,
            'mimeType': item.mimeType,
            'isVideo': item.isVideo,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> moveMedia(MediaItem item, {required String targetAlbum}) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('moveMedia', {
            'contentUri': item.contentUri,
            'targetAlbum': targetAlbum,
            'displayName': item.displayName,
            'mimeType': item.mimeType,
            'isVideo': item.isVideo,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<BatchMoveResult> moveMultipleMedia(
    List<MediaItem> items, {
    required String targetAlbum,
  }) async {
    if (items.isEmpty) {
      return const BatchMoveResult(movedCount: 0, failedUris: []);
    }
    if (items.length == 1) {
      final single = items.first;
      final ok = await moveMedia(single, targetAlbum: targetAlbum);
      return BatchMoveResult(
        movedCount: ok ? 1 : 0,
        failedUris: ok ? const [] : [single.contentUri],
      );
    }
    try {
      final raw = await _actionsChannel.invokeMethod<Object?>(
        'moveMultipleMedia',
        {
          'targetAlbum': targetAlbum,
          'items': items
              .map(
                (item) => {
                  'contentUri': item.contentUri,
                  'displayName': item.displayName,
                  'mimeType': item.mimeType,
                  'isVideo': item.isVideo,
                },
              )
              .toList(growable: false),
        },
      );
      if (raw is bool) {
        return BatchMoveResult(
          movedCount: 0,
          failedUris: items.map((e) => e.contentUri).toList(growable: false),
          cancelled: !raw,
        );
      }
      if (raw is Map<Object?, Object?>) {
        final movedCount = (raw['movedCount'] as num?)?.toInt() ?? 0;
        final failedRaw = raw['failedUris'];
        final failedUris = failedRaw is List
            ? failedRaw.whereType<String>().toList(growable: false)
            : const <String>[];
        final cancelled = raw['cancelled'] as bool? ?? false;
        return BatchMoveResult(
          movedCount: movedCount,
          failedUris: failedUris,
          cancelled: cancelled,
        );
      }
    } catch (_) {}
    return BatchMoveResult(
      movedCount: 0,
      failedUris: items.map((e) => e.contentUri).toList(growable: false),
    );
  }

  @override
  Future<bool> renameMedia(MediaItem item, {required String newName}) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('renameMedia', {
            'contentUri': item.contentUri,
            'newName': newName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> moveToTrash(List<MediaItem> items) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('moveToTrash', {
            'contentUris': items.map((e) => e.contentUri).toList(),
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<MediaItem>> queryTrashedMedia() async {
    try {
      final raw =
          await _actionsChannel.invokeMethod<List<Object?>>('queryTrashedMedia');
      if (raw == null) return const [];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(MediaItem.fromMap)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<bool> restoreFromTrash(List<MediaItem> items) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('restoreFromTrash', {
            'contentUris': items.map((e) => e.contentUri).toList(),
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deletePermanently(List<MediaItem> items) async {
    try {
      return await _actionsChannel.invokeMethod<bool>('deletePermanently', {
            'contentUris': items.map((e) => e.contentUri).toList(),
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<({String versionName, int versionCode})> getAppVersionInfo() async {
    try {
      final map = await _actionsChannel
          .invokeMethod<Map<Object?, Object?>>('getAppVersionInfo');
      if (map != null) {
        return (
          versionName: (map['versionName'] as String?) ?? '1.0.0',
          versionCode: (map['versionCode'] as num?)?.toInt() ?? 1,
        );
      }
    } catch (_) {}
    return (versionName: '1.0.0', versionCode: 1);
  }

  @override
  Future<bool> launchExternalUri(String uri) async {
    try {
      return await _actionsChannel
              .invokeMethod<bool>('launchExternalUri', {'uri': uri}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> saveEditedCopy({
    required MediaItem item,
    required int rotationDegrees,
    required bool flipHorizontal,
    required bool flipVertical,
    required double brightness,
    required double contrast,
    required double cropLeft,
    required double cropTop,
    required double cropWidth,
    required double cropHeight,
  }) async {
    try {
      return await _editorChannel.invokeMethod<String>('saveEditedCopy', {
        'contentUri': item.contentUri,
        'displayName': item.displayName,
        'rotationDegrees': rotationDegrees,
        'flipHorizontal': flipHorizontal,
        'flipVertical': flipVertical,
        'brightness': brightness,
        'contrast': contrast,
        'cropLeft': cropLeft,
        'cropTop': cropTop,
        'cropWidth': cropWidth,
        'cropHeight': cropHeight,
      });
    } catch (_) {
      return null;
    }
  }
}

final mediaActionsServiceProvider = Provider<MediaActionsService>((ref) {
  return AndroidMediaActionsService();
});
