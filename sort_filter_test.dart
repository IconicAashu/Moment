import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_sort_filter.dart';
import 'package:moment/features/media/presentation/sort_filter_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<MediaItem> _dataset() {
  return [
    MediaItem(
      id: 1,
      contentUri: 'content://1',
      displayName: 'B_Photo.jpg',
      mimeType: 'image/jpeg',
      isVideo: false,
      dateTaken: DateTime(2025, 3, 10),
      dateModifiedSec: 300,
      width: 1920,
      height: 1080,
      duration: Duration.zero,
      sizeBytes: 500000,
      bucketId: 'cam',
      bucketName: 'Camera',
    ),
    MediaItem(
      id: 2,
      contentUri: 'content://2',
      displayName: 'A_Video.mp4',
      mimeType: 'video/mp4',
      isVideo: true,
      dateTaken: DateTime(2025, 6, 15),
      dateModifiedSec: 100,
      width: 1920,
      height: 1080,
      duration: const Duration(seconds: 30),
      sizeBytes: 30 * 1024 * 1024, // 30 MB (Large)
      bucketId: 'dl',
      bucketName: 'Download',
    ),
    MediaItem(
      id: 3,
      contentUri: 'content://3',
      displayName: 'Screenshot_1.png',
      mimeType: 'image/png',
      isVideo: false,
      dateTaken: DateTime(2025, 1, 5),
      dateModifiedSec: 500,
      width: 1080,
      height: 2400,
      duration: Duration.zero,
      sizeBytes: 200000,
      bucketId: 'scr',
      bucketName: 'Screenshots',
    ),
    MediaItem(
      id: 4,
      contentUri: 'content://4',
      displayName: 'C_Anim.gif',
      mimeType: 'image/gif',
      isVideo: false,
      dateTaken: DateTime(2025, 4, 20),
      dateModifiedSec: 200,
      width: 500,
      height: 500,
      duration: Duration.zero,
      sizeBytes: 1200000,
      bucketId: 'dl',
      bucketName: 'Download',
    ),
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('All 7 MediaSortOption modes sort accurately', () {
    final items = _dataset();

    expect(
      applyMediaSort(items, MediaSortOption.newestFirst).map((e) => e.id),
      [2, 4, 1, 3],
    );
    expect(
      applyMediaSort(items, MediaSortOption.oldestFirst).map((e) => e.id),
      [3, 1, 4, 2],
    );
    expect(
      applyMediaSort(items, MediaSortOption.largestFirst).map((e) => e.id),
      [2, 4, 1, 3],
    );
    expect(
      applyMediaSort(items, MediaSortOption.smallestFirst).map((e) => e.id),
      [3, 1, 4, 2],
    );
    expect(
      applyMediaSort(items, MediaSortOption.nameAZ).map((e) => e.id),
      [2, 1, 4, 3],
    );
    expect(
      applyMediaSort(items, MediaSortOption.nameZA).map((e) => e.id),
      [3, 4, 1, 2],
    );
    expect(
      applyMediaSort(items, MediaSortOption.recentlyModified).map((e) => e.id),
      [3, 1, 4, 2],
    );
  });

  test('Combined filters, date range, and empty results work cleanly', () {
    final items = _dataset();
    final favs = {'content://1', 'content://2'};

    expect(
      applyMediaFilter(
        items,
        const MediaFilterConfig(filterType: MediaFilterType.gifs),
        favs,
      ).map((e) => e.id),
      [4],
    );
    expect(
      applyMediaFilter(
        items,
        const MediaFilterConfig(filterType: MediaFilterType.largeFiles),
        favs,
      ).map((e) => e.id),
      [2],
    );
    expect(
      applyMediaFilter(
        items,
        MediaFilterConfig(
          filterType: MediaFilterType.favorites,
          dateRange: DateTimeRange(
            start: DateTime(2025, 3, 1),
            end: DateTime(2025, 4, 1),
          ),
        ),
        favs,
      ).map((e) => e.id),
      [1],
    );
    expect(
      applyMediaFilter(
        items,
        MediaFilterConfig(
          dateRange: DateTimeRange(
            start: DateTime(2020, 1, 1),
            end: DateTime(2020, 1, 2),
          ),
        ),
        favs,
      ),
      isEmpty,
    );
  });

  test('Sorts and filters 5,000 media items responsively', () {
    final base = DateTime(2025, 1, 1);
    final large = List.generate(
      5000,
      (i) => MediaItem(
        id: i,
        contentUri: 'content://$i',
        displayName: 'IMG_${5000 - i}.jpg',
        mimeType: 'image/jpeg',
        isVideo: i % 10 == 0,
        dateTaken: base.add(Duration(minutes: i)),
        dateModifiedSec: 1700000000 + i,
        width: 1920,
        height: 1080,
        duration: Duration.zero,
        sizeBytes: (i % 100) * 1024,
        bucketId: 'cam',
        bucketName: 'Camera',
      ),
    );

    final filtered = applyMediaFilter(
      large,
      const MediaFilterConfig(filterType: MediaFilterType.photosOnly),
      const {},
    );
    expect(filtered.length, 4500);
    final sorted = applyMediaSort(filtered, MediaSortOption.nameAZ);
    expect(sorted.first.displayName, 'IMG_1.jpg');
  });

  test('Sort preferences persist across container restarts', () async {
    final c1 = ProviderContainer();
    await c1.read(photosSortProvider.notifier).setSort(MediaSortOption.largestFirst);
    await c1.read(albumsSortProvider.notifier).setSort(AlbumSortOption.nameAZ);
    c1.dispose();

    final c2 = ProviderContainer();
    addTearDown(c2.dispose);
    c2.read(photosSortProvider);
    c2.read(albumsSortProvider);
    // Allow async _load() to complete
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c2.read(photosSortProvider), MediaSortOption.largestFirst);
    expect(c2.read(albumsSortProvider), AlbumSortOption.nameAZ);
  });
}
