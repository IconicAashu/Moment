import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../media/domain/media_item.dart';
import '../domain/duplicate_finder.dart';

abstract interface class DuplicateScannerService {
  Future<DuplicateScanResult> scanDuplicates(
    List<MediaItem> items, {
    void Function(int processed, int total)? onProgress,
  });

  Future<void> cancelScan();
}

class AndroidDuplicateScannerService implements DuplicateScannerService {
  static const MethodChannel _channel =
      MethodChannel('com.moment.moment/duplicates');

  @override
  Future<DuplicateScanResult> scanDuplicates(
    List<MediaItem> items, {
    void Function(int processed, int total)? onProgress,
  }) async {
    if (items.isEmpty) {
      return const DuplicateScanResult();
    }

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onScanProgress' && onProgress != null) {
        final args = call.arguments as Map<Object?, Object?>?;
        final processed = (args?['processed'] as num?)?.toInt() ?? 0;
        final total = (args?['total'] as num?)?.toInt() ?? items.length;
        onProgress(processed, total);
      }
    });

    try {
      final payload = items
          .map(
            (m) => {
              'contentUri': m.contentUri,
              'isVideo': m.isVideo,
              'sizeBytes': m.sizeBytes,
              'dateModifiedSec': m.dateModifiedSec,
            },
          )
          .toList(growable: false);

      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'scanDuplicates',
        {'items': payload},
      );
      if (raw == null) {
        return const DuplicateScanResult();
      }

      final wasCancelled = (raw['cancelled'] as bool?) ?? false;
      final processed = (raw['processed'] as num?)?.toInt() ?? 0;
      final rawItems = (raw['items'] as List<Object?>?) ?? const [];

      final itemMap = {for (final m in items) m.contentUri: m};
      final hashed = <HashedMediaItem>[];
      for (final entry in rawItems) {
        if (entry is Map<Object?, Object?>) {
          final uri = entry['contentUri'] as String?;
          final media = uri != null ? itemMap[uri] : null;
          if (media != null) {
            hashed.add(
              HashedMediaItem(
                item: media,
                sha256: entry['sha256'] as String?,
                dhash: entry['dhash'] as String?,
              ),
            );
          }
        }
      }

      return await compute(
        _computeGroups,
        _ComputeArgs(
          hashed: hashed,
          processedCount: processed,
          wasCancelled: wasCancelled,
        ),
      );
    } on MissingPluginException {
      return const DuplicateScanResult();
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> cancelScan() async {
    try {
      await _channel.invokeMethod<bool>('cancelScan');
    } catch (_) {}
  }
}

class _ComputeArgs {
  const _ComputeArgs({
    required this.hashed,
    required this.processedCount,
    required this.wasCancelled,
  });

  final List<HashedMediaItem> hashed;
  final int processedCount;
  final bool wasCancelled;
}

DuplicateScanResult _computeGroups(_ComputeArgs args) {
  return buildDuplicateGroups(
    args.hashed,
    processedCount: args.processedCount,
    wasCancelled: args.wasCancelled,
  );
}

final duplicateScannerServiceProvider = Provider<DuplicateScannerService>((ref) {
  return AndroidDuplicateScannerService();
});
