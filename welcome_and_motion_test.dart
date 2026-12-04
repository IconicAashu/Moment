import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/core/theme/theme_provider.dart';
import 'package:moment/features/albums/presentation/albums_screen.dart';
import 'package:moment/features/explore/presentation/explore_screen.dart';
import 'package:moment/features/main_scaffold.dart';
import 'package:moment/features/media/data/media_actions_service.dart';
import 'package:moment/features/media/data/media_permission_service.dart';
import 'package:moment/features/media/data/media_store_repository.dart';
import 'package:moment/features/media/domain/media_info.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_permission_status.dart';
import 'package:moment/features/photos/presentation/photos_screen.dart';
import 'package:moment/features/settings/presentation/settings_screen.dart';
import 'package:moment/features/viewer/presentation/video_player_screen.dart';
import 'package:moment/features/welcome/presentation/welcome_provider.dart';
import 'package:moment/features/welcome/presentation/welcome_screen.dart';
import 'package:moment/main.dart';
import 'package:moment/shared/widgets/moment_opening_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class _PermStub implements MediaPermissionService {
  @override
  Future<MediaPermissionStatus> checkPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<MediaPermissionStatus> requestPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<bool> openAppSettings() async => true;
}

class _RepoStub implements MediaStoreRepository {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  @override
  Stream<void> get onMediaChanged => _controller.stream;

  @override
  Future<List<MediaItem>> scanMedia() async => const [];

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

class _ActionsStub implements MediaActionsService {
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
  Future<bool> moveMedia(MediaItem item, {required String targetAlbum}) async =>
      true;

  @override
  Future<BatchMoveResult> moveMultipleMedia(
    List<MediaItem> items, {
    required String targetAlbum,
  }) async =>
      BatchMoveResult(movedCount: items.length, failedUris: const []);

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
  testWidgets(
    'First launch shows OpeningOverlay then WelcomeScreen, persists Get Started, and skips Welcome on subsequent launch',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaPermissionServiceProvider.overrideWithValue(_PermStub()),
            mediaStoreRepositoryProvider.overrideWithValue(_RepoStub()),
            mediaActionsServiceProvider.overrideWithValue(_ActionsStub()),
          ],
          child: const MomentApp(),
        ),
      );

      // Opening overlay plays on launch
      expect(find.byType(MomentOpeningOverlay), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();

      // Opening overlay completes and WelcomeScreen is shown on first launch
      expect(find.byType(MomentOpeningOverlay), findsNothing);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('Your moments, beautifully organized.'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      // Tap Get Started -> persists flag and transitions to main Photos screen
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.text('Photos'), findsWidgets);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kFirstLaunchCompletedKey), isTrue);

      // Theme changes do not reset first-launch flag
      await tester.pumpWidget(const SizedBox.shrink());
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      await container.read(amoledDarkProvider.notifier).setAmoled(true);
      expect(prefs.getBool(kFirstLaunchCompletedKey), isTrue);

      // Subsequent launch skips WelcomeScreen
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaPermissionServiceProvider.overrideWithValue(_PermStub()),
            mediaStoreRepositoryProvider.overrideWithValue(_RepoStub()),
            mediaActionsServiceProvider.overrideWithValue(_ActionsStub()),
          ],
          child: const MomentApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(MainScaffold), findsOneWidget);
      expect(find.text('Photos'), findsWidgets);

      // Switching tabs and resuming from background never replays opening overlay
      await tester.tap(find.bySemanticsLabel('Albums'));
      await tester.pumpAndSettle();
      expect(find.byType(MomentOpeningOverlay), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byType(MomentOpeningOverlay), findsNothing);
    },
  );

  testWidgets(
    'VideoPlayerScreen enables continuous looping after initialize and before play',
    (tester) async {
      final calls = <String>[];
      final fakeController = _FakeVideoController(calls: calls);
      final video = MediaItem(
        id: 42,
        contentUri: 'content://media/external/video/media/42',
        displayName: 'CLIP_42.mp4',
        mimeType: 'video/mp4',
        isVideo: true,
        dateTaken: DateTime(2025, 1, 1),
        dateModifiedSec: 1700000000,
        width: 1920,
        height: 1080,
        duration: const Duration(seconds: 12),
        sizeBytes: 4096,
        bucketId: '1',
        bucketName: 'Camera',
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: VideoPlayerScreen(
              video: video,
              controllerFactory: (_) => fakeController,
              videoSurfaceBuilder: (_) => const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(calls, ['initialize', 'setLooping:true', 'play']);
      expect(fakeController.value.isLooping, isTrue);
      expect(fakeController.value.isPlaying, isTrue);
    },
  );

  testWidgets(
    'VideoPlayerScreen handles initialization failure gracefully',
    (tester) async {
      final calls = <String>[];
      final fakeController =
          _FakeVideoController(calls: calls, failInitialize: true);
      final video = MediaItem(
        id: 43,
        contentUri: 'content://media/external/video/media/43',
        displayName: 'BROKEN.mp4',
        mimeType: 'video/mp4',
        isVideo: true,
        dateTaken: DateTime(2025, 1, 1),
        dateModifiedSec: 1700000000,
        width: 1920,
        height: 1080,
        duration: const Duration(seconds: 5),
        sizeBytes: 1024,
        bucketId: '1',
        bucketName: 'Camera',
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: VideoPlayerScreen(
              video: video,
              controllerFactory: (_) => fakeController,
              videoSurfaceBuilder: (_) => const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Unable to play this video'), findsOneWidget);
      expect(calls, ['initialize']);
    },
  );

  testWidgets(
    'MainScaffold lazily mounts tabs on first visit and preserves state across switches',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        kFirstLaunchCompletedKey: true,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaPermissionServiceProvider.overrideWithValue(_PermStub()),
            mediaStoreRepositoryProvider.overrideWithValue(_RepoStub()),
            mediaActionsServiceProvider.overrideWithValue(_ActionsStub()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MainScaffold(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();

      // Only PhotosScreen is mounted initially
      expect(find.byType(PhotosScreen), findsOneWidget);
      expect(find.byType(AlbumsScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ExploreScreen, skipOffstage: false), findsNothing);
      expect(find.byType(SettingsScreen, skipOffstage: false), findsNothing);

      // Tap Settings -> SettingsScreen mounts without mounting Explore/Albums
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(AlbumsScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ExploreScreen, skipOffstage: false), findsNothing);

      // Switching back to Photos preserves both mounted tabs
      await tester.tap(find.bySemanticsLabel('Photos'));
      await tester.pumpAndSettle();
      expect(find.byType(PhotosScreen), findsOneWidget);
      expect(find.byType(SettingsScreen, skipOffstage: false), findsOneWidget);

      // Rapid tab switches complete cleanly without animation conflicts
      await tester.tap(find.bySemanticsLabel('Albums'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.bySemanticsLabel('Explore'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MomentOpeningOverlay completes cleanly in Light, Dark, and True AMOLED themes without OverflowBox',
    (tester) async {
      for (final theme in [
        AppTheme.light(),
        AppTheme.dark(amoled: false),
        AppTheme.dark(amoled: true),
      ]) {
        bool completed = false;
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(theme),
            child: MaterialApp(
              theme: theme,
              home: MomentOpeningOverlay(
                onCompleted: () => completed = true,
              ),
            ),
          ),
        );
        expect(find.byType(OverflowBox), findsNothing);
        await tester.pump(const Duration(milliseconds: 1000));
        expect(completed, isTrue);
        expect(tester.takeException(), isNull);
      }
    },
  );
}

class _FakeVideoController extends ValueNotifier<VideoPlayerValue>
    implements VideoPlayerController {
  _FakeVideoController({
    required this.calls,
    this.failInitialize = false,
  }) : super(const VideoPlayerValue(duration: Duration.zero));

  final List<String> calls;
  final bool failInitialize;

  @override
  Future<void> initialize() async {
    calls.add('initialize');
    if (failInitialize) {
      throw Exception('Failed to open video');
    }
    value = const VideoPlayerValue(
      duration: Duration(seconds: 12),
      size: Size(1920, 1080),
      isInitialized: true,
    );
  }

  @override
  Future<void> setLooping(bool looping) async {
    calls.add('setLooping:$looping');
    value = value.copyWith(isLooping: looping);
  }

  @override
  Future<void> play() async {
    calls.add('play');
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    value = value.copyWith(position: position);
  }

  @override
  Future<void> dispose() async {
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
