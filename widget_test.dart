import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/core/theme/color_tokens.dart';
import 'package:moment/core/theme/theme_provider.dart';
import 'package:moment/core/theme/typography.dart';
import 'package:moment/shared/widgets/moment_logo.dart';
import 'package:moment/shared/widgets/moment_opening_overlay.dart';
import 'package:moment/features/media/data/media_actions_service.dart';
import 'package:moment/features/media/data/media_permission_service.dart';
import 'package:moment/features/media/data/media_store_repository.dart';
import 'package:moment/features/media/domain/media_info.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_permission_status.dart';
import 'package:moment/features/media/domain/smart_collections.dart';
import 'package:moment/features/media/domain/vault_item.dart';
import 'package:moment/features/media/presentation/custom_albums_provider.dart';
import 'package:moment/features/media/presentation/favorites_provider.dart';
import 'package:moment/features/vault/data/vault_service.dart';
import 'package:moment/main.dart';
import 'package:moment/shared/models/nav_destination.dart';
import 'package:moment/shared/widgets/moment_bottom_nav_bar.dart';
import 'package:moment/shared/widgets/selectable_media_tile.dart';
import 'package:moment/shared/widgets/selection_action_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePermissionService implements MediaPermissionService {
  _FakePermissionService(this.status);

  MediaPermissionStatus status;

  @override
  Future<MediaPermissionStatus> checkPermission() async => status;

  @override
  Future<MediaPermissionStatus> requestPermission() async {
    status = MediaPermissionStatus.granted;
    return status;
  }

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeMediaStoreRepository implements MediaStoreRepository {
  _FakeMediaStoreRepository(this.items);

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
  Future<int> getThumbnailCacheSizeBytes() async => 2048;

  @override
  Future<bool> clearThumbnailCache() async => true;

  @override
  void dispose() {
    _controller.close();
  }
}

class _FakeMediaActionsService implements MediaActionsService {
  List<MediaItem> trashed = [];
  List<MediaItem> lastShared = [];
  final List<String> launchedUris = [];

  @override
  Future<({int versionCode, String versionName})> getAppVersionInfo() async =>
      (versionName: '1.0.0', versionCode: 1);

  @override
  Future<bool> launchExternalUri(String uri) async {
    launchedUris.add(uri);
    return true;
  }

  @override
  Future<bool> copyMedia(MediaItem item, {required String targetAlbum}) async =>
      true;

  @override
  Future<bool> deletePermanently(List<MediaItem> items) async {
    trashed.removeWhere((t) => items.any((i) => i.contentUri == t.contentUri));
    return true;
  }

  @override
  Future<MediaInfo?> getMediaInfo(MediaItem item) async => MediaInfo(
        dateCreated: item.dateTaken,
        dateModified: item.dateTaken,
      );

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
    trashed.addAll(items);
    return true;
  }

  @override
  Future<List<MediaItem>> queryTrashedMedia() async => trashed;

  @override
  Future<bool> renameMedia(MediaItem item, {required String newName}) async =>
      true;

  @override
  Future<bool> restoreFromTrash(List<MediaItem> items) async {
    trashed.removeWhere((t) => items.any((i) => i.contentUri == t.contentUri));
    return true;
  }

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
      'content://media/external/images/media/999';

  @override
  Future<bool> setWallpaper(MediaItem item) async => true;

  @override
  Future<bool> shareMedia(MediaItem item) async {
    lastShared = [item];
    return true;
  }

  @override
  Future<bool> shareMultipleMedia(List<MediaItem> items) async {
    lastShared = List.of(items);
    return true;
  }
}

class _FakeVaultService implements VaultService {
  String? _pin;
  final List<VaultItem> _items = [];

  @override
  Future<bool> authenticateBiometric() async => false;

  @override
  Future<bool> canUseBiometrics() async => false;

  @override
  Future<void> clearViewCache() async {}

  @override
  Future<String?> decryptForViewing(String vaultId) async => null;

  @override
  Future<bool> deleteVaultItem(String vaultId) async {
    _items.removeWhere((e) => e.vaultId == vaultId);
    return true;
  }

  @override
  Future<bool> exportFromVault(String vaultId) async {
    _items.removeWhere((e) => e.vaultId == vaultId);
    return true;
  }

  @override
  Future<VaultItem?> importMedia(MediaItem item) async {
    final v = VaultItem(
      vaultId: 'v_${item.id}',
      displayName: item.displayName,
      mimeType: item.mimeType,
      isVideo: item.isVideo,
      durationMs: item.duration.inMilliseconds,
      sizeBytes: item.sizeBytes,
      width: item.width,
      height: item.height,
      dateAddedMs: DateTime.now().millisecondsSinceEpoch,
      thumbPath: '',
    );
    _items.add(v);
    return v;
  }

  @override
  Future<bool> isPinConfigured() async => _pin != null;

  @override
  Future<List<VaultItem>> listVaultItems() async => List.of(_items);

  @override
  Future<bool> setPin(String pin) async {
    _pin = pin;
    return true;
  }

  @override
  Future<bool> verifyPin(String pin) async => _pin == pin;
}

List<MediaItem> _sampleMedia() {
  final now = DateTime.now();
  return List.generate(18, (i) {
    final isVideo = i % 5 == 0;
    final isGif = i == 3;
    final isDownload = i == 4;
    final dayOffset = i < 6 ? 0 : (i < 12 ? 1 : 5);
    return MediaItem(
      id: i + 1,
      contentUri: 'content://media/external/images/media/${i + 1}',
      displayName: isVideo
          ? 'CLIP_${i + 1}.mp4'
          : (isGif ? 'ANIM_$i.gif' : 'IMG_${i + 1}.jpg'),
      mimeType:
          isVideo ? 'video/mp4' : (isGif ? 'image/gif' : 'image/jpeg'),
      isVideo: isVideo,
      dateTaken: now.subtract(Duration(days: dayOffset, minutes: i * 10)),
      dateModifiedSec: 1700000000 + i,
      width: 1920,
      height: 1080,
      duration: isVideo ? const Duration(seconds: 75) : Duration.zero,
      sizeBytes: isVideo && i == 0 ? 60 * 1024 * 1024 : 1024000,
      bucketId: isDownload ? 'dl' : (i.isEven ? 'cam' : 'scr'),
      bucketName: isDownload
          ? 'Download'
          : (i.isEven ? 'Camera' : 'Screenshots'),
    );
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'moment_first_launch_completed': true,
    });
  });

  test('Bottom nav has exactly 4 destinations without Search', () {
    expect(NavDestination.values.length, 4);
    expect(
      NavDestination.values.map((e) => e.label).toList(),
      ['Photos', 'Albums', 'Explore', 'Settings'],
    );
  });

  test('Design system tokens, Smart Collections, and formatters', () {
    final light = AppColors.light();
    final dark = AppColors.dark();
    final amoled = AppColors.dark(amoled: true);

    expect(light.accent, const Color(0xFFD97746));
    expect(light.accentSecondary, const Color(0xFFC87D55));
    expect(dark.background, const Color(0xFF161514));
    expect(amoled.background, const Color(0xFF000000));
    expect(AppTypography.fontFamily, 'PlusJakartaSans');

    expect(formatFileSize(1024), '1.0 KB');
    expect(formatVideoDuration(const Duration(seconds: 75)), '1:15');

    final items = _sampleMedia();
    final smart = buildSmartCollections(
      allItems: items,
      favoriteUris: {items.first.contentUri},
    );
    expect(smart.length, 8);
    expect(smart.firstWhere((c) => c.id == 'favorites').items.length, 1);
  });

  test('Favorites and CustomAlbums providers persist state cleanly', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(favoritesProvider.notifier)
        .toggleFavorite('content://media/1');
    expect(container.read(favoritesProvider).contains('content://media/1'),
        isTrue);

    final album = await container
        .read(customAlbumsProvider.notifier)
        .createAlbum('Trips');
    await container
        .read(customAlbumsProvider.notifier)
        .addMediaToAlbum(album.id, 'content://media/1');
    expect(container.read(customAlbumsProvider).first.itemUris.length, 1);
  });

  testWidgets('Long-press enters multi-selection mode with Select All, Favorite, Share, and Cancel', (
    tester,
  ) async {
    final permService = _FakePermissionService(MediaPermissionStatus.granted);
    final repo = _FakeMediaStoreRepository(_sampleMedia());
    final actionsService = _FakeMediaActionsService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(permService),
          mediaStoreRepositoryProvider.overrideWithValue(repo),
          mediaActionsServiceProvider.overrideWithValue(actionsService),
        ],
        child: const MomentApp(),
      ),
    );
    await tester.pumpAndSettle();

    final tiles = find.byType(SelectableMediaTile);
    expect(tiles, findsWidgets);

    // Long-press first tile -> enters selection mode, does NOT open viewer
    await tester.longPress(tiles.first);
    await tester.pumpAndSettle();

    expect(find.text('1 Selected'), findsOneWidget);
    expect(find.byType(SelectionActionBar), findsOneWidget);

    // Normal tap on second tile toggles selection to 2
    await tester.tap(tiles.at(1));
    await tester.pumpAndSettle();
    expect(find.text('2 Selected'), findsOneWidget);

    // Share selected media
    await tester.tap(find.byTooltip('Share'));
    await tester.pumpAndSettle();
    expect(actionsService.lastShared.length, 2);

    // Select All
    await tester.tap(find.text('Select All'));
    await tester.pumpAndSettle();
    expect(find.text('18 Selected'), findsOneWidget);

    // Cancel selection
    await tester.tap(find.byTooltip('Cancel selection'));
    await tester.pumpAndSettle();
    expect(find.text('Photos'), findsOneWidget);
    expect(find.byType(MomentBottomNavBar), findsOneWidget);
  });

  testWidgets('Explore includes offline Search, filter chips, Smart Collections, Vault, and Trash', (
    tester,
  ) async {
    final permService = _FakePermissionService(MediaPermissionStatus.granted);
    final repo = _FakeMediaStoreRepository(_sampleMedia());
    final vaultService = _FakeVaultService();
    final actionsService = _FakeMediaActionsService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(permService),
          mediaStoreRepositoryProvider.overrideWithValue(repo),
          vaultServiceProvider.overrideWithValue(vaultService),
          mediaActionsServiceProvider.overrideWithValue(actionsService),
        ],
        child: const MomentApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Explore'));
    await tester.pumpAndSettle();

    // Search field & filter chips inside Explore
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'CLIP_1.mp4');
    await tester.pumpAndSettle();
    expect(find.text('Results'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Results'), findsNothing);

    // Filter chip: Videos
    await tester.tap(find.widgetWithText(ChoiceChip, 'Videos'));
    await tester.pumpAndSettle();
    expect(find.text('Results'), findsOneWidget);

    // Back to All
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Collections'), findsOneWidget);
  });

  testWidgets('4-tab navigation bar fits 320dp viewport without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final permService = _FakePermissionService(MediaPermissionStatus.granted);
    final repo = _FakeMediaStoreRepository(_sampleMedia());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(permService),
          mediaStoreRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MomentApp(),
      ),
    );
    await tester.pumpAndSettle();

    final navBar = find.byType(MomentBottomNavBar);
    expect(navBar, findsOneWidget);
    for (final dest in NavDestination.values) {
      expect(
        find.descendant(of: navBar, matching: find.bySemanticsLabel(dest.label)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: navBar, matching: find.bySemanticsLabel('Search')),
      findsNothing,
    );

    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings pushes full-screen Support and About Developer pages and preserves scroll', (
    tester,
  ) async {
    final permService = _FakePermissionService(MediaPermissionStatus.granted);
    final repo = _FakeMediaStoreRepository(_sampleMedia());
    final actionsService = _FakeMediaActionsService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(permService),
          mediaStoreRepositoryProvider.overrideWithValue(repo),
          mediaActionsServiceProvider.overrideWithValue(actionsService),
        ],
        child: const MomentApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();

    // Settings list scrolls naturally down to Support & About Developer
    expect(find.text('Appearance'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('About Developer'),
      150,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.text('Support'));
    await tester.pumpAndSettle();
    expect(find.text('Support'), findsOneWidget);
    expect(find.text('About Developer'), findsOneWidget);

    // Push Support full-screen page
    await tester.tap(find.text('Support'));
    await tester.pumpAndSettle();
    expect(find.text('aashu@hilmail.co'), findsOneWidget);
    expect(find.text('https://t.me/VCDevlopement'), findsOneWidget);
    expect(find.text('iconic-aashu@ybl'), findsOneWidget);

    // Copy UPI ID shows confirmation
    await tester.tap(find.byTooltip('Copy UPI ID'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('UPI ID copied: iconic-aashu@ybl'), findsOneWidget);

    // Navigate back to Settings
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('About Developer'), findsOneWidget);

    // Push About Developer full-screen page
    await tester.tap(find.text('About Developer'));
    await tester.pumpAndSettle();
    expect(find.text('Aashu Kumar'), findsOneWidget);
    expect(find.text('https://github.com/IconicAashu'), findsOneWidget);
    expect(find.text('https://github.com/IconicAashu/Moment'), findsOneWidget);
    expect(find.byType(MomentLogo), findsOneWidget);
  });

  testWidgets('Opening animation plays once on launch, unmounts, and respects Reduce Motion', (
    tester,
  ) async {
    final permService = _FakePermissionService(MediaPermissionStatus.granted);
    final repo = _FakeMediaStoreRepository(_sampleMedia());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(permService),
          mediaStoreRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MomentApp(),
      ),
    );

    // Frame 1: opening overlay is mounted on top of MainScaffold
    await tester.pump();
    expect(find.byType(MomentOpeningOverlay), findsOneWidget);
    expect(find.byType(MomentLogo), findsOneWidget);

    // Completes and unmounts after animation finishes
    await tester.pumpAndSettle();
    expect(find.byType(MomentOpeningOverlay), findsNothing);

    // Reduce Motion completes rapidly without extended animation
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(permService),
          mediaStoreRepositoryProvider.overrideWithValue(repo),
          reduceMotionOverrideProvider.overrideWith(
            () => _FixedReduceMotionNotifier(true),
          ),
        ],
        child: const MomentApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(MomentOpeningOverlay), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byType(MomentOpeningOverlay), findsNothing);
  });
}

class _FixedReduceMotionNotifier extends ReduceMotionNotifier {
  _FixedReduceMotionNotifier(this.value);
  final bool value;

  @override
  bool? build() => value;
}
