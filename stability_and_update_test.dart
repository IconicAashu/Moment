import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/features/albums/presentation/albums_screen.dart';
import 'package:moment/features/media/data/media_actions_service.dart';
import 'package:moment/features/media/data/media_permission_service.dart';
import 'package:moment/features/media/data/media_store_repository.dart';
import 'package:moment/features/media/domain/media_info.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_permission_status.dart';
import 'package:moment/features/media/domain/vault_item.dart';
import 'package:moment/features/settings/presentation/settings_screen.dart';
import 'package:moment/features/vault/data/vault_service.dart';
import 'package:moment/features/vault/presentation/vault_screen.dart';
import 'package:moment/shared/widgets/moment_opening_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestPermissionService implements MediaPermissionService {
  @override
  Future<MediaPermissionStatus> checkPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<MediaPermissionStatus> requestPermission() async =>
      MediaPermissionStatus.granted;

  @override
  Future<bool> openAppSettings() async => true;
}

class _TestMediaStoreRepository implements MediaStoreRepository {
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
  Future<int> getThumbnailCacheSizeBytes() async => 4096;

  @override
  Future<bool> clearThumbnailCache() async => true;

  @override
  void dispose() {
    _controller.close();
  }
}

class _TestMediaActionsService implements MediaActionsService {
  final List<String> launchedUris = [];
  String versionName = '1.0.0';
  int versionCode = 1;

  @override
  Future<({int versionCode, String versionName})> getAppVersionInfo() async =>
      (versionName: versionName, versionCode: versionCode);

  @override
  Future<bool> launchExternalUri(String uri) async {
    launchedUris.add(uri);
    return true;
  }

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

Widget _buildAlbumsHarness({
  required MediaActionsService actionsService,
}) {
  final controller = ScrollController();
  return ProviderScope(
    overrides: [
      mediaPermissionServiceProvider.overrideWithValue(_TestPermissionService()),
      mediaStoreRepositoryProvider.overrideWithValue(_TestMediaStoreRepository()),
      mediaActionsServiceProvider.overrideWithValue(actionsService),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: AlbumsScreen(scrollController: controller),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Create Album dialog back/cancel/confirm regression', () {
    testWidgets(
      'Cancel, barrier dismiss, system back, and repeated open/close do not throw after controller disposal',
      (tester) async {
        final actions = _TestMediaActionsService();
        await tester.pumpWidget(_buildAlbumsHarness(actionsService: actions));
        await tester.pumpAndSettle();

        // 1. Open -> type -> Cancel
        await tester.tap(find.byTooltip('Create custom album'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Temp');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);

        // 2. Open -> type -> system back (handlePopRoute)
        await tester.tap(find.byTooltip('Create custom album'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'BackTest');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);

        // 3. Open -> confirm creation & preserve existing custom albums
        await tester.tap(find.byTooltip('Create custom album'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Roadtrip');
        await tester.tap(find.text('Create'));
        await tester.pumpAndSettle();
        expect(find.text('Roadtrip'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 4. Open again -> barrier tap dismiss -> existing album remains intact
        await tester.tap(find.byTooltip('Create custom album'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Roadtrip'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('MomentOpeningOverlay startup animation', () {
    testWidgets('completes smoothly within ~950ms', (tester) async {
      bool completed = false;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: MomentOpeningOverlay(
              onCompleted: () => completed = true,
            ),
          ),
        ),
      );

      expect(completed, isFalse);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(completed, isTrue);
    });

    testWidgets('completes quickly when Reduce Motion is enabled',
        (tester) async {
      bool completed = false;
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.light(),
              home: MomentOpeningOverlay(
                onCompleted: () => completed = true,
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(completed, isTrue);
    });
  });

  group('About Application & GitHub-only manual updates', () {
    testWidgets(
      'SettingsScreen renders Get Latest Version only and opens official GitHub Releases',
      (tester) async {
        final actions = _TestMediaActionsService()
          ..versionName = '1.0.1'
          ..versionCode = 2;
        final controller = ScrollController();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mediaPermissionServiceProvider
                  .overrideWithValue(_TestPermissionService()),
              mediaStoreRepositoryProvider
                  .overrideWithValue(_TestMediaStoreRepository()),
              mediaActionsServiceProvider.overrideWithValue(actions),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: SettingsScreen(scrollController: controller),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('About Application'),
          200,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.drag(find.byType(ListView), const Offset(0, -240));
        await tester.pumpAndSettle();

        expect(find.text('About Application'), findsOneWidget);
        expect(find.text('Version 1.0.1 (Build 2)'), findsOneWidget);
        expect(
          find.text(
            'Download the latest version from GitHub Releases. Updates are installed manually.',
          ),
          findsOneWidget,
        );
        expect(find.text('Get Latest Version'), findsOneWidget);
        expect(find.text('Check for Updates'), findsNothing);
        expect(find.text('Automatic Update'), findsNothing);

        await tester.tap(find.text('Get Latest Version'));
        await tester.pumpAndSettle();

        expect(
          actions.launchedUris,
          ['https://github.com/IconicAashu/Moment/releases'],
        );
      },
    );
  });

  group('Vault background auto-lock & view cache cleanup', () {
    testWidgets(
      'VaultScreen locks and clears view cache when app goes to background',
      (tester) async {
        final vault = _TestVaultService();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              vaultServiceProvider.overrideWithValue(vault),
              mediaPermissionServiceProvider
                  .overrideWithValue(_TestPermissionService()),
              mediaStoreRepositoryProvider
                  .overrideWithValue(_TestMediaStoreRepository()),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const VaultScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Enter PIN and unlock
        await tester.enterText(find.byType(TextField).first, '1234');
        await tester.tap(find.text('Unlock'));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Lock vault'), findsOneWidget);

        // App moves to background -> vault auto-locks and clears view cache
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(vault.clearCacheCalls, greaterThanOrEqualTo(1));

        // Returning to foreground shows locked PIN prompt
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(find.text('Unlock'), findsOneWidget);
      },
    );
  });
}

class _TestVaultService implements VaultService {
  int clearCacheCalls = 0;

  @override
  Future<bool> authenticateBiometric() async => false;

  @override
  Future<bool> canUseBiometrics() async => false;

  @override
  Future<void> clearViewCache() async {
    clearCacheCalls++;
  }

  @override
  Future<String?> decryptForViewing(String vaultId) async => null;

  @override
  Future<bool> deleteVaultItem(String vaultId) async => true;

  @override
  Future<bool> exportFromVault(String vaultId) async => true;

  @override
  Future<VaultItem?> importMedia(MediaItem item) async => null;

  @override
  Future<bool> isPinConfigured() async => true;

  @override
  Future<List<VaultItem>> listVaultItems() async => const [];

  @override
  Future<bool> setPin(String pin) async => true;

  @override
  Future<bool> verifyPin(String pin) async => pin == '1234';
}
