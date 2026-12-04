import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/media_permission_view.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/moment_button.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../media/domain/media_info.dart';
import '../../media/presentation/media_library_provider.dart';
import 'duplicate_finder_provider.dart';

enum _DuplicateFilter {
  all('All'),
  exact('Exact'),
  similar('Similar'),
  videos('Videos');

  const _DuplicateFilter(this.label);
  final String label;
}

class DuplicateFinderScreen extends ConsumerStatefulWidget {
  const DuplicateFinderScreen({super.key});

  @override
  ConsumerState<DuplicateFinderScreen> createState() =>
      _DuplicateFinderScreenState();
}

class _DuplicateFinderScreenState extends ConsumerState<DuplicateFinderScreen> {
  _DuplicateFilter _filter = _DuplicateFilter.all;
  bool _autoScanTriggered = false;

  Future<void> _confirmDelete() async {
    final state = ref.read(duplicateFinderProvider);
    final count = state.selectedForDeleteUris.length;
    if (count == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move Duplicates to Trash?'),
        content: Text(
          'Move $count selected duplicate(s) to Recently Deleted to free ${formatFileSize(state.selectedDeleteBytes)}? One copy in each group will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Move to Trash'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(duplicateFinderProvider.notifier).deleteSelected();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Moved $count duplicate(s) to Recently Deleted'
              : 'Deletion cancelled or failed',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final library = ref.watch(mediaLibraryProvider);
    final dupState = ref.watch(duplicateFinderProvider);

    if (!_autoScanTriggered &&
        library.permissionStatus.hasAccess &&
        !library.isLoading &&
        !dupState.hasScanned &&
        !dupState.isScanning) {
      _autoScanTriggered = true;
      Future.microtask(() {
        if (mounted) {
          ref.read(duplicateFinderProvider.notifier).startScan();
        }
      });
    }

    final groups = switch (_filter) {
      _DuplicateFilter.all => dupState.result.allGroups,
      _DuplicateFilter.exact => dupState.result.exactPhotoGroups,
      _DuplicateFilter.similar => dupState.result.similarPhotoGroups,
      _DuplicateFilter.videos => dupState.result.duplicateVideoGroups,
    };

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Text('Duplicate Finder', style: typography.headline),
        actions: [
          if (dupState.isScanning)
            TextButton(
              onPressed: () =>
                  ref.read(duplicateFinderProvider.notifier).cancelScan(),
              child: Text(
                'Cancel',
                style: typography.callout.copyWith(color: colors.danger),
              ),
            )
          else if (library.permissionStatus.hasAccess)
            IconButton(
              tooltip: 'Rescan library',
              onPressed: () =>
                  ref.read(duplicateFinderProvider.notifier).startScan(),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: !library.permissionStatus.hasAccess
          ? MediaPermissionView(
              status: library.permissionStatus,
              onRequestPermission: () =>
                  ref.read(mediaLibraryProvider.notifier).requestPermission(),
              onOpenSettings: () =>
                  ref.read(mediaLibraryProvider.notifier).openAppSettings(),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.space16,
                    AppDimensions.space8,
                    AppDimensions.space16,
                    AppDimensions.space12,
                  ),
                  child: MomentCard(
                    child: dupState.isScanning
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scanning ${dupState.processedCount} of ${dupState.totalCount} items...',
                                style: typography.headline,
                              ),
                              const SizedBox(height: AppDimensions.space12),
                              LinearProgressIndicator(
                                value: dupState.progress,
                                color: colors.accent,
                                backgroundColor: colors.surfaceSecondary,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${dupState.result.totalGroups} Duplicate Groups',
                                      style: typography.headline,
                                    ),
                                    const SizedBox(height: 2.0),
                                    Text(
                                      dupState.result.wasCancelled
                                          ? 'Scan cancelled (${dupState.result.processedCount} checked)'
                                          : 'Recoverable: ${formatFileSize(dupState.result.totalRecoverableBytes)}',
                                      style: typography.footnote,
                                    ),
                                  ],
                                ),
                              ),
                              if (!dupState.hasScanned)
                                MomentButton(
                                  label: 'Scan',
                                  onPressed: () => ref
                                      .read(duplicateFinderProvider.notifier)
                                      .startScan(),
                                ),
                            ],
                          ),
                  ),
                ),
                SizedBox(
                  height: 38.0,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.space16,
                    ),
                    scrollDirection: Axis.horizontal,
                    itemCount: _DuplicateFilter.values.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppDimensions.space8),
                    itemBuilder: (context, index) {
                      final f = _DuplicateFilter.values[index];
                      final selected = f == _filter;
                      return ChoiceChip(
                        label: Text(
                          f.label,
                          style: typography.footnote.copyWith(
                            color: selected ? Colors.white : colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: selected,
                        onSelected: (_) => setState(() => _filter = f),
                        selectedColor: colors.accent,
                        backgroundColor: colors.surface,
                        side: BorderSide(
                          color: selected ? colors.accent : colors.separator,
                          width: 0.5,
                        ),
                        shape: const StadiumBorder(),
                        showCheckmark: false,
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppDimensions.space12),
                Expanded(
                  child: groups.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppDimensions.space24),
                            child: MomentCard(
                              padding:
                                  const EdgeInsets.all(AppDimensions.space24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: AppDimensions.iconXLarge,
                                    color: colors.accent,
                                  ),
                                  const SizedBox(height: AppDimensions.space12),
                                  Text(
                                    dupState.isScanning
                                        ? 'Analyzing Media...'
                                        : 'No Duplicates Found',
                                    style: typography.title3,
                                  ),
                                  const SizedBox(height: AppDimensions.space8),
                                  Text(
                                    dupState.isScanning
                                        ? 'Comparing file hashes and perceptual image signatures off the main thread.'
                                        : 'Your local library has no matching duplicates in this category.',
                                    style: typography.subheadline,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppDimensions.space16,
                            0,
                            AppDimensions.space16,
                            100.0,
                          ),
                          itemCount: groups.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppDimensions.space12),
                          itemBuilder: (context, index) {
                            final group = groups[index];
                            final keepUri = dupState.keepUriFor(group);
                            return MomentCard(
                              padding:
                                  const EdgeInsets.all(AppDimensions.space12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${group.category.label} • ${group.items.length} copies',
                                          style: typography.callout.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => ref
                                            .read(
                                                duplicateFinderProvider.notifier)
                                            .toggleSelectGroup(group),
                                        child: Text(
                                          'Toggle Group',
                                          style: typography.caption.copyWith(
                                            color: colors.accent,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppDimensions.space8),
                                  SizedBox(
                                    height: 156.0,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: group.items.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(
                                        width: AppDimensions.space8,
                                      ),
                                      itemBuilder: (context, itemIdx) {
                                        final item = group.items[itemIdx];
                                        final isKeep =
                                            item.contentUri == keepUri;
                                        final isDelete = dupState
                                            .selectedForDeleteUris
                                            .contains(item.contentUri);
                                        return SizedBox(
                                          width: 112.0,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: GestureDetector(
                                                  onTap: () {
                                                    final notifier = ref.read(
                                                        duplicateFinderProvider
                                                            .notifier);
                                                    if (isKeep) return;
                                                    notifier.toggleDeleteItem(
                                                      group,
                                                      item.contentUri,
                                                    );
                                                  },
                                                  onLongPress: () => ref
                                                      .read(
                                                          duplicateFinderProvider
                                                              .notifier)
                                                      .setKeepCopy(
                                                        group,
                                                        item.contentUri,
                                                      ),
                                                  child: Stack(
                                                    fit: StackFit.expand,
                                                    children: [
                                                      MediaThumbnail(
                                                        item: item,
                                                      ),
                                                      Positioned(
                                                        top: 4.0,
                                                        left: 4.0,
                                                        child: GestureDetector(
                                                          onTap: () => ref
                                                              .read(
                                                                  duplicateFinderProvider
                                                                      .notifier)
                                                              .setKeepCopy(
                                                                group,
                                                                item.contentUri,
                                                              ),
                                                          child: Container(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                              horizontal: 6.0,
                                                              vertical: 2.0,
                                                            ),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: isKeep
                                                                  ? colors
                                                                      .accent
                                                                  : const Color(
                                                                      0x99000000),
                                                              borderRadius:
                                                                  AppDimensions
                                                                      .borderRadiusCompact,
                                                            ),
                                                            child: Text(
                                                              isKeep
                                                                  ? 'Keep'
                                                                  : 'Set Keep',
                                                              style: typography
                                                                  .caption
                                                                  .copyWith(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      if (!isKeep)
                                                        Positioned(
                                                          top: 4.0,
                                                          right: 4.0,
                                                          child: Container(
                                                            width: 20.0,
                                                            height: 20.0,
                                                            decoration:
                                                                BoxDecoration(
                                                              shape: BoxShape
                                                                  .circle,
                                                              color: isDelete
                                                                  ? colors
                                                                      .danger
                                                                  : const Color(
                                                                      0x66000000),
                                                              border:
                                                                  Border.all(
                                                                color: Colors
                                                                    .white,
                                                                width: 1.5,
                                                              ),
                                                            ),
                                                            child: isDelete
                                                                ? const Icon(
                                                                    Icons
                                                                        .check_rounded,
                                                                    size: 13.0,
                                                                    color: Colors
                                                                        .white,
                                                                  )
                                                                : null,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4.0),
                                              Text(
                                                formatFileSize(item.sizeBytes),
                                                style: typography.caption,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                '${item.width}×${item.height}',
                                                style: typography.caption
                                                    .copyWith(fontSize: 10.5),
                                                maxLines: 1,
                                              ),
                                            ],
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
                ),
              ],
            ),
      bottomNavigationBar: dupState.selectedForDeleteUris.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.space16),
                child: MomentButton(
                  label:
                      'Move ${dupState.selectedForDeleteUris.length} to Trash (${formatFileSize(dupState.selectedDeleteBytes)})',
                  isFullWidth: true,
                  onPressed: _confirmDelete,
                ),
              ),
            )
          : null,
    );
  }
}
