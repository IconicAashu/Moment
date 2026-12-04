import 'package:flutter/foundation.dart';
import '../../media/domain/media_item.dart';

enum DuplicateCategory {
  exactPhotos('Exact Duplicates'),
  similarPhotos('Similar Photos'),
  duplicateVideos('Duplicate Videos');

  const DuplicateCategory(this.label);
  final String label;
}

@immutable
class HashedMediaItem {
  const HashedMediaItem({
    required this.item,
    this.sha256,
    this.dhash,
  });

  final MediaItem item;
  final String? sha256;
  final String? dhash;
}

@immutable
class DuplicateGroup {
  const DuplicateGroup({
    required this.id,
    required this.category,
    required this.items,
    required this.keepUri,
  });

  final String id;
  final DuplicateCategory category;
  final List<MediaItem> items;
  final String keepUri;

  int get recoverableBytes {
    int total = 0;
    for (final item in items) {
      if (item.contentUri != keepUri) {
        total += item.sizeBytes;
      }
    }
    return total;
  }

  DuplicateGroup copyWith({String? keepUri}) {
    return DuplicateGroup(
      id: id,
      category: category,
      items: items,
      keepUri: keepUri ?? this.keepUri,
    );
  }
}

@immutable
class DuplicateScanResult {
  const DuplicateScanResult({
    this.exactPhotoGroups = const [],
    this.similarPhotoGroups = const [],
    this.duplicateVideoGroups = const [],
    this.processedCount = 0,
    this.wasCancelled = false,
  });

  final List<DuplicateGroup> exactPhotoGroups;
  final List<DuplicateGroup> similarPhotoGroups;
  final List<DuplicateGroup> duplicateVideoGroups;
  final int processedCount;
  final bool wasCancelled;

  List<DuplicateGroup> get allGroups => [
        ...exactPhotoGroups,
        ...similarPhotoGroups,
        ...duplicateVideoGroups,
      ];

  int get totalGroups =>
      exactPhotoGroups.length +
      similarPhotoGroups.length +
      duplicateVideoGroups.length;

  int get totalRecoverableBytes =>
      allGroups.fold(0, (sum, g) => sum + g.recoverableBytes);
}

/// Computes the 64-bit Hamming distance between two 16-char hex dHashes.
int hammingDistanceHex(String hexA, String hexB) {
  if (hexA.length != 16 || hexB.length != 16) return 64;
  final a = BigInt.parse(hexA, radix: 16);
  final b = BigInt.parse(hexB, radix: 16);
  var xor = a ^ b;
  int count = 0;
  while (xor != BigInt.zero) {
    xor = xor & (xor - BigInt.one);
    count++;
  }
  return count;
}

/// Multi-stage duplicate grouping:
/// 1. Exact byte-level SHA-256 matches (separated into Photos and Videos).
/// 2. Perceptual dHash matches (Hamming <= [maxHammingDistance]) with compatible
///    aspect ratio for resized/compressed visually similar images.
/// Never classifies items as duplicates based only on dimensions or file size.
DuplicateScanResult buildDuplicateGroups(
  List<HashedMediaItem> hashedItems, {
  int maxHammingDistance = 5,
  int? processedCount,
  bool wasCancelled = false,
}) {
  final exactPhotoBuckets = <String, List<MediaItem>>{};
  final exactVideoBuckets = <String, List<MediaItem>>{};
  final exactMatchedUris = <String>{};

  for (final entry in hashedItems) {
    final sha = entry.sha256;
    if (sha == null || sha.isEmpty || entry.item.sizeBytes <= 0) continue;
    if (entry.item.isVideo) {
      exactVideoBuckets.putIfAbsent(sha, () => []).add(entry.item);
    } else {
      exactPhotoBuckets.putIfAbsent(sha, () => []).add(entry.item);
    }
  }

  final exactPhotoGroups = <DuplicateGroup>[];
  for (final entry in exactPhotoBuckets.entries) {
    if (entry.value.length < 2) continue;
    final sorted = _sortBestOriginalFirst(entry.value);
    for (final m in sorted) {
      exactMatchedUris.add(m.contentUri);
    }
    exactPhotoGroups.add(
      DuplicateGroup(
        id: 'exact_img_${entry.key}',
        category: DuplicateCategory.exactPhotos,
        items: sorted,
        keepUri: sorted.first.contentUri,
      ),
    );
  }

  final duplicateVideoGroups = <DuplicateGroup>[];
  for (final entry in exactVideoBuckets.entries) {
    if (entry.value.length < 2) continue;
    final sorted = _sortBestOriginalFirst(entry.value);
    for (final m in sorted) {
      exactMatchedUris.add(m.contentUri);
    }
    duplicateVideoGroups.add(
      DuplicateGroup(
        id: 'exact_vid_${entry.key}',
        category: DuplicateCategory.duplicateVideos,
        items: sorted,
        keepUri: sorted.first.contentUri,
      ),
    );
  }

  // Stage 2: Perceptual dHash clustering for remaining non-video images
  final candidates = hashedItems
      .where(
        (e) =>
            !e.item.isVideo &&
            !exactMatchedUris.contains(e.item.contentUri) &&
            e.dhash != null &&
            e.dhash!.length == 16,
      )
      .toList(growable: false);

  final visited = List<bool>.filled(candidates.length, false);
  final similarPhotoGroups = <DuplicateGroup>[];

  for (int i = 0; i < candidates.length; i++) {
    if (visited[i]) continue;
    final anchor = candidates[i];
    final cluster = <MediaItem>[anchor.item];
    visited[i] = true;

    for (int j = i + 1; j < candidates.length; j++) {
      if (visited[j]) continue;
      final other = candidates[j];
      if ((anchor.item.aspectRatio - other.item.aspectRatio).abs() > 0.08) {
        continue;
      }
      if (hammingDistanceHex(anchor.dhash!, other.dhash!) <=
          maxHammingDistance) {
        cluster.add(other.item);
        visited[j] = true;
      }
    }

    if (cluster.length >= 2) {
      final sorted = _sortBestOriginalFirst(cluster);
      similarPhotoGroups.add(
        DuplicateGroup(
          id: 'similar_${anchor.dhash}_${sorted.first.id}',
          category: DuplicateCategory.similarPhotos,
          items: sorted,
          keepUri: sorted.first.contentUri,
        ),
      );
    }
  }

  return DuplicateScanResult(
    exactPhotoGroups: exactPhotoGroups,
    similarPhotoGroups: similarPhotoGroups,
    duplicateVideoGroups: duplicateVideoGroups,
    processedCount: processedCount ?? hashedItems.length,
    wasCancelled: wasCancelled,
  );
}

List<MediaItem> _sortBestOriginalFirst(List<MediaItem> items) {
  final copy = List<MediaItem>.from(items);
  copy.sort((a, b) {
    final pixelsA = a.width * a.height;
    final pixelsB = b.width * b.height;
    if (pixelsA != pixelsB) return pixelsB.compareTo(pixelsA);
    if (a.sizeBytes != b.sizeBytes) return b.sizeBytes.compareTo(a.sizeBytes);
    return a.dateTaken.compareTo(b.dateTaken);
  });
  return copy;
}
