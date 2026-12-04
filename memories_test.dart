import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moment/core/theme/app_theme.dart';
import 'package:moment/core/theme/theme_provider.dart';
import 'package:moment/features/media/data/media_permission_service.dart';
import 'package:moment/features/media/data/media_store_repository.dart';
import 'package:moment/features/media/domain/media_item.dart';
import 'package:moment/features/media/domain/media_permission_status.dart';
import 'package:moment/features/memories/domain/memories_engine.dart';
import 'package:moment/features/memories/presentation/memories_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem _memItem(
  int id,
  DateTime dateTaken, {
  bool isVideo = false,
  String? uri,
}) {
  return MediaItem(
    id: id,
    contentUri: uri ?? 'content://media/$id',
    displayName: isVideo ? 'VID_$id.mp4' : 'IMG_$id.jpg',
    mimeType: isVideo ? 'video/mp4' : 'image/jpeg',
    isVideo: isVideo,
    dateTaken: dateTaken,
    dateModifiedSec: 1700000000 + id,
    width: 1920,
    height: 1080,
    duration: isVideo ? const Duration(seconds: 12) : Duration.zero,
    sizeBytes: 1024000,
    bucketId: 'cam',
    bucketName: 'Camera',
  );
}

class _DeniedPermService implements MediaPermissionService {
  @override
  Future<MediaPermissionStatus> checkPermission() async =>
      MediaPermissionStatus.denied;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<MediaPermissionStatus> requestPermission() async =>
      MediaPermissionStatus.denied;
}

class _GrantedPermService implements MediaPermissionService {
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Groups On This Day memories by year and excludes invalid/future/duplicate/vault items', () {
    final now = DateTime(2026, 12, 2, 10, 0);
    final items = [
      _memItem(1, DateTime(2025, 12, 2, 9, 0)), // 1 Year Ago
      _memItem(2, DateTime(2024, 12, 2, 14, 0), isVideo: true), // 2 Years Ago
      _memItem(3, DateTime(2025, 12, 2, 9, 0), uri: 'content://media/1'), // duplicate URI
      _memItem(4, DateTime(2026, 12, 2, 8, 0)), // Same year -> excluded
      _memItem(5, DateTime(2028, 12, 2, 8, 0)), // Future-dated -> excluded
      _memItem(6, DateTime.fromMillisecondsSinceEpoch(0)), // Invalid epoch -> excluded
      _memItem(7, DateTime(2024, 12, 2, 18, 0), uri: 'content://vault/7'), // Vault excluded
      _memItem(8, DateTime(2024, 5, 1, 12, 0)), // Different day -> excluded
    ];

    final groups = buildOnThisDayMemories(
      items,
      now: now,
      excludedUris: const {'content://vault/7'},
    );

    expect(groups.length, 2);
    expect(groups[0].year, 2025);
    expect(groups[0].dateLabel, '1 Year Ago • 2025');
    expect(groups[0].items.map((e) => e.id), [1]);
    expect(groups[1].year, 2024);
    expect(groups[1].dateLabel, '2 Years Ago • 2024');
    expect(groups[1].items.map((e) => e.id), [2]);
  });

  testWidgets('MemoriesScreen handles empty, disabled, and permission-denied states', (
    tester,
  ) async {
    // 1. Permission denied
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(_DeniedPermService()),
          mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MemoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Allow Media Access'), findsOneWidget);

    // 2. Empty memories
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(_GrantedPermService()),
          mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MemoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No Memories Today'), findsOneWidget);

    // 3. Disabled memories
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          mediaPermissionServiceProvider.overrideWithValue(_GrantedPermService()),
          mediaStoreRepositoryProvider.overrideWithValue(_FakeRepo(const [])),
          memoriesEnabledProvider.overrideWith(() => _DisabledMemoriesNotifier()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MemoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Memories Disabled'), findsOneWidget);
  });
}

class _DisabledMemoriesNotifier extends MemoriesEnabledNotifier {
  @override
  bool build() => false;
}
