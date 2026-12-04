import 'package:flutter/foundation.dart';

/// Immutable representation of an image or video indexed from Android MediaStore.
@immutable
class MediaItem {
  const MediaItem({
    required this.id,
    required this.contentUri,
    required this.displayName,
    required this.mimeType,
    required this.isVideo,
    required this.dateTaken,
    required this.dateModifiedSec,
    required this.width,
    required this.height,
    required this.duration,
    required this.sizeBytes,
    required this.bucketId,
    required this.bucketName,
  });

  final int id;
  final String contentUri;
  final String displayName;
  final String mimeType;
  final bool isVideo;
  final DateTime dateTaken;
  final int dateModifiedSec;
  final int width;
  final int height;
  final Duration duration;
  final int sizeBytes;
  final String bucketId;
  final String bucketName;

  bool get isScreenshot =>
      bucketName.toLowerCase().contains('screenshot') ||
      displayName.toLowerCase().startsWith('screenshot');

  double get aspectRatio {
    if (width > 0 && height > 0) return width / height;
    return 1.0;
  }

  factory MediaItem.fromMap(Map<Object?, Object?> map) {
    final dateMs = (map['dateTakenMs'] as num?)?.toInt() ?? 0;
    final durMs = (map['durationMs'] as num?)?.toInt() ?? 0;
    return MediaItem(
      id: (map['id'] as num?)?.toInt() ?? 0,
      contentUri: (map['contentUri'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? 'Media',
      mimeType: (map['mimeType'] as String?) ?? '',
      isVideo: (map['isVideo'] as bool?) ?? false,
      dateTaken: DateTime.fromMillisecondsSinceEpoch(dateMs),
      dateModifiedSec: (map['dateModifiedSec'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      duration: Duration(milliseconds: durMs),
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      bucketId: (map['bucketId'] as String?) ?? '',
      bucketName: (map['bucketName'] as String?) ?? 'Other',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MediaItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          isVideo == other.isVideo &&
          dateModifiedSec == other.dateModifiedSec;

  @override
  int get hashCode => Object.hash(id, isVideo, dateModifiedSec);
}

/// Chronological date section for the Photos timeline.
@immutable
class MediaDateGroup {
  const MediaDateGroup({
    required this.title,
    required this.items,
  });

  final String title;
  final List<MediaItem> items;
}

/// Device folder / bucket aggregated from MediaStore items.
@immutable
class MediaAlbum {
  const MediaAlbum({
    required this.id,
    required this.name,
    required this.items,
  });

  final String id;
  final String name;
  final List<MediaItem> items;

  int get count => items.length;
  MediaItem get coverItem => items.first;
}

/// Groups chronologically sorted media items by calendar day.
List<MediaDateGroup> groupMediaByDate(
  List<MediaItem> items, {
  DateTime? now,
  bool ascending = false,
}) {
  if (items.isEmpty) return const [];

  final referenceNow = now ?? DateTime.now();
  final today = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);
  final yesterday = today.subtract(const Duration(days: 1));

  final Map<DateTime, List<MediaItem>> grouped = {};
  for (final item in items) {
    final day = DateTime(
      item.dateTaken.year,
      item.dateTaken.month,
      item.dateTaken.day,
    );
    grouped.putIfAbsent(day, () => []).add(item);
  }

  final sortedDays = grouped.keys.toList()
    ..sort((a, b) => ascending ? a.compareTo(b) : b.compareTo(a));
  return sortedDays.map((day) {
    final String label;
    if (day == today) {
      label = 'Today';
    } else if (day == yesterday) {
      label = 'Yesterday';
    } else if (day.year == today.year) {
      label = '${_monthNames[day.month - 1]} ${day.day}';
    } else {
      label = '${_monthNames[day.month - 1]} ${day.day}, ${day.year}';
    }
    return MediaDateGroup(title: label, items: grouped[day]!);
  }).toList();
}

/// Aggregates MediaStore items into device albums sorted by item count descending.
List<MediaAlbum> buildAlbumsFromMedia(List<MediaItem> items) {
  if (items.isEmpty) return const [];
  final Map<String, List<MediaItem>> buckets = {};
  final Map<String, String> names = {};

  for (final item in items) {
    final key = item.bucketId.isNotEmpty ? item.bucketId : item.bucketName;
    buckets.putIfAbsent(key, () => []).add(item);
    names[key] = item.bucketName.isNotEmpty ? item.bucketName : 'Other';
  }

  final albums = buckets.entries
      .map(
        (entry) => MediaAlbum(
          id: entry.key,
          name: names[entry.key]!,
          items: entry.value,
        ),
      )
      .toList()
    ..sort((a, b) => b.count.compareTo(a.count));

  return albums;
}

/// Formats video duration cleanly (e.g. `0:14`, `1:05:22`).
String formatVideoDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;
  if (totalSeconds <= 0) return '0:00';
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final secPadded = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final minPadded = minutes.toString().padLeft(2, '0');
    return '$hours:$minPadded:$secPadded';
  }
  return '$minutes:$secPadded';
}

const _monthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
