import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/features/albums/presentation/album_detail_screen.dart';
import 'package:moment/features/main_scaffold.dart';
import 'package:moment/features/media/data/media_actions_service.dart';
import 'package:moment/features/media/data/media_permission_service.dart';
import 'package:moment/features/media/data/media_store_repository.dart';
import 'package:moment/features/media/domain/media_info.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_permission_status.dart';
import 'package:moment/features/media/presentation/custom_albums_provider.dart';
import 'package:moment/shared/widgets/moment_bottom_nav_bar.dart';
import 'package:moment/shared/widgets/selection_action_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem _fakeItem(int id) => MediaItem(
      id: id,
      contentUri: 'content://media/external/images/media/$id',
      displayName: 'IMG_$id.jpg',
      mimeType: 'image/jpeg',
      sizeBytes: 2048,
      width: 1080,
      height: 1920,
      dateTaken: DateTime(2025, 1, 1, 12, 0, id),
      dateModifiedSec: 1700000000 + id,
      duration: Duration.zero,
      bucketId: '1',
      bucketName: 'Camera',
      isVideo: false,
    );

class _FakePerm implements MediaPermissionService {
  @override
  Future<MediaPermissionStatus> checkPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<MediaPermissionStatus> requestPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeRepo implements MediaStoreRepository {
  _FakeRepo(this.items);
  final List<MediaItem> items;
  final StreamController<void> _controller = StreamController<void>.broadcast();

  @override
  Stream<void> get onMediaChanged => _controller.stream;

  @override
  Future<List<MediaItem>> scanMedia() async => items;

  @override
  String? getCachedThumbnailPath(MediaItem item, {int size = 360}) => null;

  @override
  Future<String?> getThumbnailPath(MediaItem item, {int size = 360}) async =>
      null;

  @override
  Future<int> getThumbnailCacheSizeBytes() async => 0;

  @override
  Future<bool> clearThumbnailCache() async => true;

  @override
  void dispose() => _controller.close();
}

class _FakeBatchActionsService implements MediaActionsService {
  int batchMoveCalls = 0;
  int singleMoveCalls = 0;
  List<MediaItem> lastBatchItems = const [];
  BatchMoveResult nextBatchResult =
      const BatchMoveResult(movedCount: 0, failedUris: []);

  @override
  Future<({int versionCode, String versionName})> getAppVersionInfo() async =>
      (versionName: '1.0.0', versionCode: 1);

  @override
  Future<bool> launchExternalUri(String uri) async => true;

  @override
  Future<bool> copyMedia(MediaItem item, {required String targetAlbum}) async =>
      true;

  @override
  Future<bool> deletePermanently(List<MediaItem> items) async => true;

  @override
  Future<MediaInfo?> getMediaInfo(MediaItem item) async => null;

  @override
  Future<bool> moveMedia(MediaItem item, {required String targetAlbum}) async {
    singleMoveCalls++;
    return true;
  }

  @override
  Future<BatchMoveResult> moveMultipleMedia(
    List<MediaItem> items, {
    required String targetAlbum,
  }) async {
    batchMoveCalls++;
    lastBatchItems = List.of(items);
    return nextBatchResult;
  }

  @override
  Future<bool> moveToTrash(List<MediaItem> items) async => true;

  @override
  Future<List<MediaItem>> queryTrashedMedia() async => const [];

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'moment_first_launch_completed': true,
    });
  });

  group('Add Photos to Existing Albums', () {
    test('addItemsToAlbum deduplicates entries and preserves existing items',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(customAlbumsProvider.notifier);
      final album = await notifier.createAlbum('Favorites 2');
      final firstAdded = await notifier.addItemsToAlbum(
        album.id,
        ['content://1', 'content://2'],
      );
      expect(firstAdded, 2);

      // Adding overlap + 1 new item only adds the 1 new item
      final secondAdded = await notifier.addItemsToAlbum(
        album.id,
        ['content://2', 'content://3', 'content://3'],
      );
      expect(secondAdded, 1);

      final updated =
          container.read(customAlbumsProvider).firstWhere((a) => a.id == album.id);
      expect(updated.itemUris.length, 3);
      expect(
        updated.itemUris.toSet(),
        {'content://1', 'content://2', 'content://3'},
      );
    });

    testWidgets(
      'AlbumDetailScreen Add Photos picker selects multiple photos, prevents duplicates, and refreshes album',
      (tester) async {
        final items = List.generate(4, (i) => _fakeItem(i + 1));
        final container = ProviderContainer(
          overrides: [
            mediaPermissionServiceProvider.overrideWithValue(_FakePerm()),
            mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(items)),
            mediaActionsServiceProvider
                .overrideWithValue(_FakeBatchActionsService()),
          ],
        );
        addTearDown(container.dispose);

        final album = await container
            .read(customAlbumsProvider.notifier)
            .createAlbum('Travel');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: AlbumDetailScreen(
                title: album.name,
                items: const [],
                customAlbumId: album.id,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No media items in Travel'), findsOneWidget);
        expect(find.text('Add Photos'), findsOneWidget);

        await tester.tap(find.text('Add Photos'));
        await tester.pumpAndSettle();

        expect(find.text('Add to Travel'), findsOneWidget);
        expect(find.text('4 available'), findsOneWidget);

        // Select two items from picker grid
        await tester.tap(find.byKey(const ValueKey('picker_false_1')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('picker_false_2')));
        await tester.pump();

        expect(find.text('2 Selected'), findsOneWidget);
        expect(find.text('Add to Album (2)'), findsOneWidget);

        await tester.tap(find.text('Add to Album (2)'));
        await tester.pumpAndSettle();

        // Back on AlbumDetailScreen, refreshed immediately with 2 items
        expect(find.text('2 Items'), findsOneWidget);
        expect(find.text('Added 2 items to Travel'), findsOneWidget);
      },
    );

    testWidgets('SelectionActionBar Add to Album adds items to custom album',
        (tester) async {
      final items = [_fakeItem(10), _fakeItem(11)];
      final container = ProviderContainer(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(_FakePerm()),
          mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(items)),
          mediaActionsServiceProvider
              .overrideWithValue(_FakeBatchActionsService()),
        ],
      );
      addTearDown(container.dispose);

      final album = await container
          .read(customAlbumsProvider.notifier)
          .createAlbum('Trip');
      bool doneCalled = false;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              bottomNavigationBar: SelectionActionBar(
                selectedItems: items,
                onDone: () => doneCalled = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add to Album'));
      await tester.pumpAndSettle();

      expect(find.text('Trip'), findsOneWidget);
      await tester.tap(find.text('Trip'));
      await tester.pumpAndSettle();

      expect(doneCalled, isTrue);
      final updated =
          container.read(customAlbumsProvider).firstWhere((a) => a.id == album.id);
      expect(updated.itemUris.length, 2);
      expect(find.text('Added 2 items to Trip'), findsOneWidget);
    });
  });

  group('Batch Move & Single Permission Request', () {
    test(
      'AndroidMediaActionsService.moveMultipleMedia issues a single moveMultipleMedia channel call for 5 and 20 items',
      () async {
        const channel = MethodChannel('com.moment.moment/actions');
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          final args = call.arguments as Map<Object?, Object?>;
          final items = args['items'] as List<Object?>;
          return {
            'movedCount': items.length - 1,
            'failedUris': ['content://media/external/images/media/1'],
            'cancelled': false,
          };
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        final service = AndroidMediaActionsService();
        final five = List.generate(5, (i) => _fakeItem(i + 1));
        final twenty = List.generate(20, (i) => _fakeItem(i + 1));

        final res5 = await service.moveMultipleMedia(five, targetAlbum: 'MOMENT');
        expect(calls.length, 1);
        expect(calls.first.method, 'moveMultipleMedia');
        expect(res5.movedCount, 4);
        expect(res5.failedUris, ['content://media/external/images/media/1']);

        calls.clear();
        final res20 =
            await service.moveMultipleMedia(twenty, targetAlbum: 'MOMENT');
        expect(calls.length, 1);
        expect(calls.first.method, 'moveMultipleMedia');
        expect(res20.movedCount, 19);
      },
    );

    testWidgets(
      'SelectionActionBar Move to Folder triggers one batch call and reports partial failure safely',
      (tester) async {
        final items = List.generate(5, (i) => _fakeItem(i + 1));
        final fakeActions = _FakeBatchActionsService()
          ..nextBatchResult = BatchMoveResult(
            movedCount: 4,
            failedUris: [items.first.contentUri],
          );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaPermissionServiceProvider.overrideWithValue(_FakePerm()),
              mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(items)),
              mediaActionsServiceProvider.overrideWithValue(fakeActions),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                bottomNavigationBar: SelectionActionBar(
                  selectedItems: items,
                  onDone: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Move to Folder'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move'));
        await tester.pumpAndSettle();

        expect(fakeActions.batchMoveCalls, 1);
        expect(fakeActions.singleMoveCalls, 0);
        expect(fakeActions.lastBatchItems.length, 5);
        expect(find.text('Moved 4 of 5 items (1 failed)'), findsOneWidget);
      },
    );
  });

  group('Bottom Navigation Blur Fade & Photos Auto-Hide', () {
    testWidgets(
      'MainScaffold hides bottom nav while scrolling down on Photos, restores when stopped, and keeps visible on Albums',
      (tester) async {
        final items = List.generate(60, (i) => _fakeItem(i + 1));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaPermissionServiceProvider.overrideWithValue(_FakePerm()),
              mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(items)),
              mediaActionsServiceProvider
                  .overrideWithValue(_FakeBatchActionsService()),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const MainScaffold(),
            ),
          ),
        );
        // Let opening animation complete
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();

        expect(find.byType(MomentBottomBlurBackdrop), findsOneWidget);

        Finder dockSlideFinder() => find
            .ancestor(
              of: find.byType(MomentBottomNavBar),
              matching: find.byType(SlideTransition),
            )
            .first;

        // Initially visible
        SlideTransition slide = tester.widget<SlideTransition>(dockSlideFinder());
        expect(slide.position.value, Offset.zero);

        // Scroll down on Photos tab (hold drag so ScrollEndNotification hasn't fired yet)
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(CustomScrollView).first),
        );
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -180));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        slide = tester.widget<SlideTransition>(dockSlideFinder());
        expect(slide.position.value.dy, greaterThan(0));

        // Release finger -> ScrollEndNotification fires -> dock smoothly restores
        await gesture.up();
        await tester.pumpAndSettle();

        slide = tester.widget<SlideTransition>(dockSlideFinder());
        expect(slide.position.value, Offset.zero);

        // Switch to Albums tab -> scrolling down should NOT auto-hide dock
        await tester.tap(find.bySemanticsLabel('Albums'));
        await tester.pumpAndSettle();

        final albumsGesture = await tester.startGesture(
          tester.getCenter(find.byType(CustomScrollView).last),
        );
        await albumsGesture.moveBy(const Offset(0, -30));
        await tester.pump();
        await albumsGesture.moveBy(const Offset(0, -180));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        slide = tester.widget<SlideTransition>(dockSlideFinder());
        expect(slide.position.value, Offset.zero);
        await albumsGesture.up();
        await tester.pumpAndSettle();
      },
    );
  });
}
