import 'package:material_ui/material_ui.dart';
import '../../../core/theme/moment_icons.dart';
import 'media_item.dart';

@immutable
class SmartCollection {
  const SmartCollection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.items,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<MediaItem> items;
}

const int _kLargeVideoBytesThreshold = 50 * 1024 * 1024; // 50 MB

/// Builds the 8 automatic Smart Collections from local MediaStore items and Favorites.
List<SmartCollection> buildSmartCollections({
  required List<MediaItem> allItems,
  required Set<String> favoriteUris,
  DateTime? now,
}) {
  final referenceNow = now ?? DateTime.now();
  final recentCutoff = referenceNow.subtract(const Duration(days: 7));

  final favorites = allItems
      .where((m) => favoriteUris.contains(m.contentUri))
      .toList(growable: false);
  final recent = allItems
      .where((m) => m.dateTaken.isAfter(recentCutoff))
      .toList(growable: false);
  final camera = allItems
      .where((m) => m.bucketName.toLowerCase() == 'camera')
      .toList(growable: false);
  final screenshots =
      allItems.where((m) => m.isScreenshot).toList(growable: false);
  final downloads = allItems
      .where((m) => m.bucketName.toLowerCase().contains('download'))
      .toList(growable: false);
  final gifs = allItems
      .where((m) =>
          m.mimeType.toLowerCase() == 'image/gif' ||
          m.displayName.toLowerCase().endsWith('.gif'))
      .toList(growable: false);
  final videos = allItems.where((m) => m.isVideo).toList(growable: false);
  final largeVideos = allItems
      .where((m) => m.isVideo && m.sizeBytes >= _kLargeVideoBytesThreshold)
      .toList(growable: false);

  return [
    SmartCollection(
      id: 'favorites',
      title: 'Favorites',
      subtitle: '${favorites.length} starred items',
      icon: MomentIcons.favorite,
      items: favorites,
    ),
    SmartCollection(
      id: 'recent',
      title: 'Recently Added',
      subtitle: '${recent.length} items in last 7 days',
      icon: MomentIcons.recent,
      items: recent,
    ),
    SmartCollection(
      id: 'camera',
      title: 'Camera',
      subtitle: '${camera.length} camera captures',
      icon: MomentIcons.camera,
      items: camera,
    ),
    SmartCollection(
      id: 'screenshots',
      title: 'Screenshots',
      subtitle: '${screenshots.length} screen captures',
      icon: MomentIcons.screenshot,
      items: screenshots,
    ),
    SmartCollection(
      id: 'downloads',
      title: 'Downloads',
      subtitle: '${downloads.length} downloaded items',
      icon: MomentIcons.storage,
      items: downloads,
    ),
    SmartCollection(
      id: 'gifs',
      title: 'GIFs',
      subtitle: '${gifs.length} animated GIFs',
      icon: Icons.gif_box_rounded,
      items: gifs,
    ),
    SmartCollection(
      id: 'videos',
      title: 'Videos',
      subtitle: '${videos.length} local videos',
      icon: MomentIcons.video,
      items: videos,
    ),
    SmartCollection(
      id: 'large_videos',
      title: 'Large Videos',
      subtitle: '${largeVideos.length} videos over 50 MB',
      icon: Icons.movie_creation_rounded,
      items: largeVideos,
    ),
  ];
}
