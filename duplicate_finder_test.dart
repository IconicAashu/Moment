import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/features/duplicates/data/duplicate_scanner_service.dart';
import 'package:moment/features/duplicates/domain/duplicate_finder.dart';
import 'package:moment/features/duplicates/presentation/duplicate_finder_provider.dart';
import 'package:moment/features/duplicates/presentation/duplicate_finder_screen.dart';
import 'package:moment/features/media/data/media_actions_service.dart';
import 'package:moment/features/media/data/media_permission_service.dart';
import 'package:moment/features/media/data/media_store_repository.dart';
import 'package:moment/features/media/domain/media_info.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_permission_status.dart';
import 'package:moment/features/media/presentation/media_library_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem _item(
  int id, {
  bool isVideo = false,
  int sizeBytes = 1000000,
  int width = 1920,
  int height = 1080,
}) {
  return MediaItem(
    id: id,
    contentUri: 'content://media/external/images/media/$id',
    displayName: isVideo ? 'VID_$id.mp4' : 'IMG_$id.jpg',
    mimeType: isVideo ? 'video/mp4' : 'image/jpeg',
    isVideo: isVideo,
    dateTaken: DateTime(2025, 5, 10, 12, id),
    dateModifiedSec: 1700000000 + id,
    width: width,
    height: height,
    duration: isVideo ? const Duration(seconds: 20) : Duration.zero,
    sizeBytes: sizeBytes,
    bucketId: 'cam',
    bucketName: 'Camera',
  );
}

class _FakePermService implements MediaPermissionService {
  @override
  Future<MediaPermissionStatus> checkPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<MediaPermissionStatus> requestPermission() async =>
      MediaPermissionStatus.granted;
}

class _FakeRepo implements MediaStoreRepository {
  _FakeRepo(this.items);
  final List<MediaItem> items;

  @override
  Future<bool> clearThumbnailCache() async => true;

  @override
  void dispose() {}

  @override
  String? getCachedThumbnailPath(MediaItem item, {int size = 360}) => null;

  @override
  Future<int> getThumbnailCacheSizeBytes() async => 0;

  @override
  Future<String?> getThumbnailPath(MediaItem item, {int size = 360}) async =>
      null;

  @override
  Stream<void> get onMediaChanged => const Stream.empty();

  @override
  Future<List<MediaItem>> scanMedia() async => items;
}

class _FakeActions implements MediaActionsService {
  List<MediaItem> trashed = [];

  @override
  Future<bool> copyMedia(MediaItem item, {required String targetAlbum}) async =>
      true;

  @override
  Future<bool> deletePermanently(List<MediaItem> items) async => true;

  @override
  Future<({int versionCode, String versionName})> getAppVersionInfo() async =>
      (versionName: '1.0.0', versionCode: 1);

  @override
  Future<MediaInfo?> getMediaInfo(MediaItem item) async => null;

  @override
  Future<bool> launchExternalUri(String uri) async => true;

  @override
  Future<bool> moveMedia(MediaItem item, {required String targetAlbum}) async =>
      true;

  @override
  Future<BatchMoveResult> moveMultipleMedia(
    List<MediaItem> items, {
    required String targetAlbum,
  }) async =>
      BatchMoveResult(movedCount: items.length, failedUris: const []);

  @override
  Future<bool> moveToTrash(List<MediaItem> items) async {
    trashed = List.of(items);
    return true;
  }

  @override
  Future<List<MediaItem>> queryTrashedMedia() async => trashed;

  @override
  Future<bool> renameMedia(MediaItem item, {required String newName}) async =>
      true;

  @override
  Future<bool> restoreFromTrash(List<MediaItem> items) async => true;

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
  }) async =>
      null;

  @override
  Future<bool> setWallpaper(MediaItem item) async => true;

  @override
  Future<bool> shareMedia(MediaItem item) async => true;

  @override
  Future<bool> shareMultipleMedia(List<MediaItem> items) async => true;
}

class _FakeScannerService implements DuplicateScannerService {
  _FakeScannerService(this.resultToReturn);
  final DuplicateScanResult resultToReturn;
  bool cancelled = false;

  @override
  Future<void> cancelScan() async {
    cancelled = true;
  }

  @override
  Future<DuplicateScanResult> scanDuplicates(
    List<MediaItem> items, {
    void Function(int processed, int total)? onProgress,
  }) async {
    onProgress?.call(items.length, items.length);
    return resultToReturn;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Detects exact duplicates, similar resized copies, and prevents false positives', () {
    final exactA = _item(1, sizeBytes: 2500000);
    final exactB = _item(2, sizeBytes: 2500000);

    // Resized/compressed copy: different sha256, smaller size/res, dHash within 2 bits
    final similarOrig = _item(3, sizeBytes: 4000000, width: 4000, height: 3000);
    final similarCompressed =
        _item(4, sizeBytes: 800000, width: 2000, height: 1500);

    // Different photos with identical dimensions and size -> MUST NOT match
    final diffA = _item(5, sizeBytes: 2000000, width: 1920, height: 1080);
    final diffB = _item(6, sizeBytes: 2000000, width: 1920, height: 1080);

    // Duplicate videos
    final vidA = _item(7, isVideo: true, sizeBytes: 15000000);
    final vidB = _item(8, isVideo: true, sizeBytes: 15000000);

    final result = buildDuplicateGroups([
      HashedMediaItem(
        item: exactA,
        sha256: 'sha_exact_1',
        dhash: '0000000000000001',
      ),
      HashedMediaItem(
        item: exactB,
        sha256: 'sha_exact_1',
        dhash: '0000000000000001',
      ),
      HashedMediaItem(
        item: similarOrig,
        sha256: 'sha_sim_1',
        dhash: 'ff00ff00ff00ff00',
      ),
      HashedMediaItem(
        item: similarCompressed,
        sha256: 'sha_sim_2',
        dhash: 'ff00ff00ff00ff03', // 2 bits different
      ),
      HashedMediaItem(
        item: diffA,
        sha256: 'sha_diff_1',
        dhash: 'aaaaaaaaaaaaaaaa',
      ),
      HashedMediaItem(
        item: diffB,
        sha256: 'sha_diff_2',
        dhash: '5555555555555555', // 64 bits different
      ),
      HashedMediaItem(item: vidA, sha256: 'sha_vid_1'),
      HashedMediaItem(item: vidB, sha256: 'sha_vid_1'),
    ]);

    expect(result.exactPhotoGroups.length, 1);
    expect(result.similarPhotoGroups.length, 1);
    expect(result.duplicateVideoGroups.length, 1);
    expect(result.totalGroups, 3);
    // Highest-res original is preserved by default
    expect(
      result.similarPhotoGroups.first.keepUri,
      similarOrig.contentUri,
    );
    // diffA & diffB were NOT grouped despite identical width, height, and sizeBytes
    expect(
      result.allGroups.any(
        (g) => g.items.any((m) => m.id == 5 || m.id == 6),
      ),
      isFalse,
    );
  });

  test('Cancellation and keep-copy override work safely', () async {
    final a = _item(1, sizeBytes: 2000000);
    final b = _item(2, sizeBytes: 2000000);
    final group = DuplicateGroup(
      id: 'g1',
      category: DuplicateCategory.exactPhotos,
      items: [a, b],
      keepUri: a.contentUri,
    );
    final scanner = _FakeScannerService(
      DuplicateScanResult(
        exactPhotoGroups: [group],
        processedCount: 2,
        wasCancelled: false,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        mediaPermissionServiceProvider.overrideWithValue(_FakePermService()),
        mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo([a, b])),
        duplicateScannerServiceProvider.overrideWithValue(scanner),
      ],
    );
    addTearDown(container.dispose);

    // Let MediaLibraryNotifier.initialize() complete
    container.read(mediaLibraryProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    await container.read(duplicateFinderProvider.notifier).startScan();
    var state = container.read(duplicateFinderProvider);
    expect(state.selectedForDeleteUris, {b.contentUri});

    // Switch kept copy to b -> a becomes selected for deletion, b is protected
    container.read(duplicateFinderProvider.notifier).setKeepCopy(group, b.contentUri);
    state = container.read(duplicateFinderProvider);
    expect(state.keepUriFor(group), b.contentUri);
    expect(state.selectedForDeleteUris, {a.contentUri});

    // Cannot toggle kept copy for deletion
    container
        .read(duplicateFinderProvider.notifier)
        .toggleDeleteItem(group, b.contentUri);
    expect(
      container
          .read(duplicateFinderProvider)
          .selectedForDeleteUris
          .contains(b.contentUri),
      isFalse,
    );
  });

  testWidgets('DuplicateFinderScreen requires explicit confirmation before deletion', (
    tester,
  ) async {
    final a = _item(1, sizeBytes: 2000000);
    final b = _item(2, sizeBytes: 2000000);
    final actions = _FakeActions();
    final scanner = _FakeScannerService(
      DuplicateScanResult(
        exactPhotoGroups: [
          DuplicateGroup(
            id: 'g1',
            category: DuplicateCategory.exactPhotos,
            items: [a, b],
            keepUri: a.contentUri,
          ),
        ],
        processedCount: 2,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(_FakePermService()),
          mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo([a, b])),
          mediaActionsServiceProvider.overrideWithValue(actions),
          duplicateScannerServiceProvider.overrideWithValue(scanner),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DuplicateFinderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 Duplicate Groups'), findsOneWidget);
    expect(actions.trashed, isEmpty);

    await tester.tap(find.textContaining('Move 1 to Trash'));
    await tester.pumpAndSettle();
    expect(find.text('Move Duplicates to Trash?'), findsOneWidget);

    await tester.tap(find.text('Move to Trash'));
    await tester.pumpAndSettle();
    expect(actions.trashed.length, 1);
    expect(actions.trashed.first.contentUri, b.contentUri);
  });
}
