import 'package:material_ui/material_ui.dart';
import 'media_item.dart';

enum MediaSortOption {
  newestFirst('Newest First'),
  oldestFirst('Oldest First'),
  largestFirst('Largest First'),
  smallestFirst('Smallest First'),
  nameAZ('Name: A–Z'),
  nameZA('Name: Z–A'),
  recentlyModified('Recently Modified');

  const MediaSortOption(this.label);
  final String label;

  bool get usesDateGrouping =>
      this == newestFirst || this == oldestFirst || this == recentlyModified;
}

enum MediaFilterType {
  all('All Media'),
  photosOnly('Photos Only'),
  videosOnly('Videos Only'),
  gifs('GIFs'),
  favorites('Favorites'),
  screenshots('Screenshots'),
  camera('Camera'),
  downloads('Downloads'),
  largeFiles('Large Files');

  const MediaFilterType(this.label);
  final String label;
}

enum AlbumSortOption {
  mostItems('Most Items'),
  nameAZ('Name: A–Z'),
  nameZA('Name: Z–A'),
  newestFirst('Newest First');

  const AlbumSortOption(this.label);
  final String label;
}

@immutable
class MediaFilterConfig {
  const MediaFilterConfig({
    this.filterType = MediaFilterType.all,
    this.dateRange,
  });

  final MediaFilterType filterType;
  final DateTimeRange? dateRange;

  bool get isDefault =>
      filterType == MediaFilterType.all && dateRange == null;

  int get activeCount =>
      (filterType != MediaFilterType.all ? 1 : 0) + (dateRange != null ? 1 : 0);

  MediaFilterConfig copyWith({
    MediaFilterType? filterType,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
  }) {
    return MediaFilterConfig(
      filterType: filterType ?? this.filterType,
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MediaFilterConfig &&
          runtimeType == other.runtimeType &&
          filterType == other.filterType &&
          dateRange == other.dateRange;

  @override
  int get hashCode => Object.hash(filterType, dateRange);
}

const int _kLargeFileBytesThreshold = 25 * 1024 * 1024; // 25 MB

/// Filters [items] locally in memory according to [config] and [favoriteUris].
List<MediaItem> applyMediaFilter(
  List<MediaItem> items,
  MediaFilterConfig config,
  Set<String> favoriteUris,
) {
  if (config.isDefault) return items;

  final rangeStart = config.dateRange != null
      ? DateTime(
          config.dateRange!.start.year,
          config.dateRange!.start.month,
          config.dateRange!.start.day,
        )
      : null;
  final rangeEnd = config.dateRange != null
      ? DateTime(
          config.dateRange!.end.year,
          config.dateRange!.end.month,
          config.dateRange!.end.day,
          23,
          59,
          59,
          999,
        )
      : null;

  return items.where((item) {
    final matchesType = switch (config.filterType) {
      MediaFilterType.all => true,
      MediaFilterType.photosOnly => !item.isVideo,
      MediaFilterType.videosOnly => item.isVideo,
      MediaFilterType.gifs => item.mimeType.toLowerCase() == 'image/gif' ||
          item.displayName.toLowerCase().endsWith('.gif'),
      MediaFilterType.favorites => favoriteUris.contains(item.contentUri),
      MediaFilterType.screenshots => item.isScreenshot,
      MediaFilterType.camera => item.bucketName.toLowerCase() == 'camera',
      MediaFilterType.downloads =>
        item.bucketName.toLowerCase().contains('download'),
      MediaFilterType.largeFiles => item.sizeBytes >= _kLargeFileBytesThreshold,
    };
    if (!matchesType) return false;

    if (rangeStart != null && rangeEnd != null) {
      if (item.dateTaken.isBefore(rangeStart) ||
          item.dateTaken.isAfter(rangeEnd)) {
        return false;
      }
    }
    return true;
  }).toList(growable: false);
}

/// Sorts [items] locally without mutating the source list.
List<MediaItem> applyMediaSort(List<MediaItem> items, MediaSortOption sort) {
  if (items.length <= 1) return items;
  final copy = List<MediaItem>.from(items);
  switch (sort) {
    case MediaSortOption.newestFirst:
      copy.sort((a, b) => b.dateTaken.compareTo(a.dateTaken));
    case MediaSortOption.oldestFirst:
      copy.sort((a, b) => a.dateTaken.compareTo(b.dateTaken));
    case MediaSortOption.largestFirst:
      copy.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    case MediaSortOption.smallestFirst:
      copy.sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
    case MediaSortOption.nameAZ:
      copy.sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
    case MediaSortOption.nameZA:
      copy.sort(
        (a, b) =>
            b.displayName.toLowerCase().compareTo(a.displayName.toLowerCase()),
      );
    case MediaSortOption.recentlyModified:
      copy.sort((a, b) => b.dateModifiedSec.compareTo(a.dateModifiedSec));
  }
  return copy;
}

/// Sorts device albums according to [sort].
List<MediaAlbum> applyAlbumSort(
  List<MediaAlbum> albums,
  AlbumSortOption sort,
) {
  if (albums.length <= 1) return albums;
  final copy = List<MediaAlbum>.from(albums);
  switch (sort) {
    case AlbumSortOption.mostItems:
      copy.sort((a, b) => b.count.compareTo(a.count));
    case AlbumSortOption.nameAZ:
      copy.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    case AlbumSortOption.nameZA:
      copy.sort(
        (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
      );
    case AlbumSortOption.newestFirst:
      copy.sort(
        (a, b) => b.coverItem.dateTaken.compareTo(a.coverItem.dateTaken),
      );
  }
  return copy;
}
