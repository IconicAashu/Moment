import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/media_permission_view.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../media/presentation/media_library_provider.dart';
import '../domain/memories_engine.dart';
import 'memory_viewer_screen.dart';

class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final typography = context.typography;
    final library = ref.watch(mediaLibraryProvider);
    final memoriesEnabled = ref.watch(memoriesEnabledProvider);
    final now = DateTime.now();

    final groups = memoriesEnabled
        ? buildOnThisDayMemories(library.items, now: now)
        : const <MemoryYearGroup>[];
    final allMemoryItems =
        groups.expand((g) => g.items).toList(growable: false);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('On This Day', style: typography.headline),
            Text(formatMonthDay(now), style: typography.caption),
          ],
        ),
      ),
      body: !library.permissionStatus.hasAccess
          ? MediaPermissionView(
              status: library.permissionStatus,
              onRequestPermission: () =>
                  ref.read(mediaLibraryProvider.notifier).requestPermission(),
              onOpenSettings: () =>
                  ref.read(mediaLibraryProvider.notifier).openAppSettings(),
            )
          : !memoriesEnabled
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.space24),
                    child: MomentCard(
                      padding: const EdgeInsets.all(AppDimensions.space24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            MomentIcons.recent,
                            size: AppDimensions.iconXLarge,
                            color: colors.accent,
                          ),
                          const SizedBox(height: AppDimensions.space12),
                          Text('Memories Disabled', style: typography.title3),
                          const SizedBox(height: AppDimensions.space8),
                          Text(
                            'Enable Memories in Settings to revisit photos and videos from this date in previous years.',
                            style: typography.subheadline,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : groups.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.space24),
                        child: MomentCard(
                          padding: const EdgeInsets.all(AppDimensions.space24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                MomentIcons.photos,
                                size: AppDimensions.iconXLarge,
                                color: colors.accent,
                              ),
                              const SizedBox(height: AppDimensions.space12),
                              Text('No Memories Today',
                                  style: typography.title3),
                              const SizedBox(height: AppDimensions.space8),
                              Text(
                                'No photos or videos from ${formatMonthDay(now)} in previous years were found on this device.',
                                style: typography.subheadline,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppDimensions.space16),
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimensions.space24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MomentSectionHeader(
                                title: group.dateLabel,
                                trailing: Text(
                                  '${group.items.length}',
                                  style: typography.footnote,
                                ),
                              ),
                              SizedBox(
                                height: 220.0,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: group.items.length,
                                  separatorBuilder: (_, _) => const SizedBox(
                                    width: AppDimensions.space8,
                                  ),
                                  itemBuilder: (context, itemIdx) {
                                    final item = group.items[itemIdx];
                                    final flatIdx = allMemoryItems.indexOf(item);
                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => MemoryViewerScreen(
                                              title: group.dateLabel,
                                              items: allMemoryItems,
                                              initialIndex:
                                                  flatIdx >= 0 ? flatIdx : 0,
                                            ),
                                          ),
                                        );
                                      },
                                      child: SizedBox(
                                        width: 176.0,
                                        child: MediaThumbnail(
                                          item: item,
                                          thumbnailSize: 600,
                                          borderRadius:
                                              AppDimensions.borderRadiusCard,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
