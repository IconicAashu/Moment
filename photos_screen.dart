import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/media_opener.dart';
import '../../../shared/widgets/media_permission_view.dart';
import '../../../shared/widgets/moment_app_bar.dart';
import '../../../shared/widgets/moment_button.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../../shared/widgets/selectable_media_tile.dart';
import '../../../shared/widgets/sort_filter_sheet.dart';
import '../../media/domain/media_item.dart';
import '../../media/domain/media_sort_filter.dart';
import '../../media/presentation/media_library_provider.dart';
import '../../media/presentation/media_selection_provider.dart';
import '../../media/presentation/sort_filter_provider.dart';

class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  final ValueNotifier<bool> _showSeparator = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _showSeparator.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrolled =
        widget.scrollController.hasClients && widget.scrollController.offset > 4;
    if (scrolled != _showSeparator.value) {
      _showSeparator.value = scrolled;
    }
  }

  void _toggleGridDensity(int currentColumns) {
    ref
        .read(gridDensityProvider.notifier)
        .setColumns(currentColumns == 3 ? 4 : 3);
  }

  void _openSortFilterSheet() {
    final sort = ref.read(photosSortProvider);
    final filter = ref.read(photosFilterProvider);
    showMediaSortFilterSheet(
      context,
      currentSort: sort,
      currentFilter: filter,
      onSortChanged: (opt) =>
          ref.read(photosSortProvider.notifier).setSort(opt),
      onFilterTypeChanged: (type) =>
          ref.read(photosFilterProvider.notifier).setFilterType(type),
      onDateRangeChanged: (range) =>
          ref.read(photosFilterProvider.notifier).setDateRange(range),
      onReset: () {
        ref.read(photosSortProvider.notifier).setSort(MediaSortOption.newestFirst);
        ref.read(photosFilterProvider.notifier).reset();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final library = ref.watch(mediaLibraryProvider);
    final visibleItems = ref.watch(filteredSortedPhotosProvider);
    final currentSort = ref.watch(photosSortProvider);
    final currentFilter = ref.watch(photosFilterProvider);
    final crossAxisCount = ref.watch(gridDensityProvider);
    final hapticEnabled = ref.watch(hapticFeedbackProvider);
    final selectedUris = ref.watch(mediaSelectionProvider);
    final isSelectionMode = selectedUris.isNotEmpty;
    final allSelected =
        visibleItems.isNotEmpty && selectedUris.length >= visibleItems.length;

    final bottomInset =
        MediaQuery.paddingOf(context).bottom + AppDimensions.bottomNavBarScrollClearance;

    final title = isSelectionMode ? '${selectedUris.length} Selected' : 'Photos';
    final subtitle = isSelectionMode
        ? 'Tap to select or deselect'
        : (library.permissionStatus.hasAccess
            ? '${visibleItems.length} Items'
            : 'All Local Media');

    final hasActiveSortOrFilter =
        !currentFilter.isDefault || currentSort != MediaSortOption.newestFirst;

    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _showSeparator,
          builder: (context, showSeparator, _) {
            return MomentAppBar(
              title: title,
              subtitle: subtitle,
              showSeparator: showSeparator,
              actions: isSelectionMode
                  ? [
                      TextButton(
                        onPressed: () {
                          final notifier =
                              ref.read(mediaSelectionProvider.notifier);
                          if (allSelected) {
                            notifier.clear();
                          } else {
                            notifier.selectAll(visibleItems);
                          }
                        },
                        child: Text(
                          allSelected ? 'None' : 'Select All',
                          style: typography.callout.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      MomentIconButton(
                        tooltip: 'Cancel selection',
                        onPressed: () =>
                            ref.read(mediaSelectionProvider.notifier).clear(),
                        icon: Icon(
                          MomentIcons.close,
                          size: AppDimensions.iconMedium,
                          color: colors.textPrimary,
                        ),
                      ),
                    ]
                  : [
                      MomentIconButton(
                        tooltip: 'Sort & Filter',
                        onPressed: _openSortFilterSheet,
                        icon: Icon(
                          MomentIcons.sort,
                          size: AppDimensions.iconMedium,
                          color: hasActiveSortOrFilter
                              ? colors.accent
                              : colors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.space8),
                      MomentIconButton(
                        tooltip: crossAxisCount == 3
                            ? 'Switch to 4-column grid'
                            : 'Switch to 3-column grid',
                        onPressed: () => _toggleGridDensity(crossAxisCount),
                        icon: Icon(
                          crossAxisCount == 3
                              ? MomentIcons.grid
                              : MomentIcons.list,
                          size: AppDimensions.iconMedium,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
            );
          },
        ),
        if (!isSelectionMode &&
            library.permissionStatus.hasAccess &&
            hasActiveSortOrFilter)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.space16,
              0,
              AppDimensions.space16,
              AppDimensions.space8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (currentSort != MediaSortOption.newestFirst)
                          Padding(
                            padding: const EdgeInsets.only(right: 6.0),
                            child: Chip(
                              label: Text(
                                currentSort.label,
                                style: typography.caption,
                              ),
                              backgroundColor: colors.surface,
                              side: BorderSide(
                                color: colors.separator,
                                width: 0.5,
                              ),
                            ),
                          ),
                        if (currentFilter.filterType != MediaFilterType.all)
                          Padding(
                            padding: const EdgeInsets.only(right: 6.0),
                            child: Chip(
                              label: Text(
                                currentFilter.filterType.label,
                                style: typography.caption.copyWith(
                                  color: colors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor:
                                  colors.accent.withValues(alpha: 0.12),
                              side: BorderSide(
                                color: colors.accent.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                          ),
                        if (currentFilter.dateRange != null)
                          Chip(
                            label: Text(
                              'Custom Dates',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor:
                                colors.accent.withValues(alpha: 0.12),
                            side: BorderSide(
                              color: colors.accent.withValues(alpha: 0.3),
                              width: 0.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    ref
                        .read(photosSortProvider.notifier)
                        .setSort(MediaSortOption.newestFirst);
                    ref.read(photosFilterProvider.notifier).reset();
                  },
                  child: Text(
                    'Reset',
                    style: typography.caption.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _buildBody(
            context,
            library: library,
            visibleItems: visibleItems,
            currentSort: currentSort,
            currentFilter: currentFilter,
            crossAxisCount: crossAxisCount,
            hapticEnabled: hapticEnabled,
            selectedUris: selectedUris,
            isSelectionMode: isSelectionMode,
            bottomInset: bottomInset,
            typography: typography,
            colors: colors,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required MediaLibraryState library,
    required List<MediaItem> visibleItems,
    required MediaSortOption currentSort,
    required MediaFilterConfig currentFilter,
    required int crossAxisCount,
    required bool hapticEnabled,
    required Set<String> selectedUris,
    required bool isSelectionMode,
    required double bottomInset,
    required dynamic typography,
    required dynamic colors,
  }) {
    if (!library.permissionStatus.hasAccess) {
      if (library.isLoading) {
        return Center(
          child: CircularProgressIndicator(color: colors.accent),
        );
      }
      return MediaPermissionView(
        status: library.permissionStatus,
        onRequestPermission: () =>
            ref.read(mediaLibraryProvider.notifier).requestPermission(),
        onOpenSettings: () =>
            ref.read(mediaLibraryProvider.notifier).openAppSettings(),
      );
    }

    if (library.isLoading && library.items.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: colors.accent),
      );
    }

    if (visibleItems.isEmpty) {
      final isFilteredEmpty =
          library.items.isNotEmpty && !currentFilter.isDefault;
      return RefreshIndicator(
        color: colors.accent,
        onRefresh: () => ref.read(mediaLibraryProvider.notifier).refreshMedia(),
        child: ListView(
          controller: widget.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppDimensions.space24,
            AppDimensions.space32,
            AppDimensions.space24,
            bottomInset,
          ),
          children: [
            MomentCard(
              padding: const EdgeInsets.all(AppDimensions.space24),
              child: Column(
                children: [
                  Icon(
                    MomentIcons.photos,
                    size: AppDimensions.iconXLarge,
                    color: colors.accent,
                  ),
                  const SizedBox(height: AppDimensions.space12),
                  Text(
                    isFilteredEmpty
                        ? 'No Matching Media'
                        : 'No Photos or Videos Found',
                    style: typography.title3,
                  ),
                  const SizedBox(height: AppDimensions.space8),
                  Text(
                    isFilteredEmpty
                        ? 'No items match the current filter or date range.'
                        : 'Capture a photo or add media to your device storage, then pull down to refresh.',
                    style: typography.subheadline,
                    textAlign: TextAlign.center,
                  ),
                  if (isFilteredEmpty) ...[
                    const SizedBox(height: AppDimensions.space16),
                    MomentButton(
                      label: 'Reset Filters',
                      onPressed: () {
                        ref.read(photosFilterProvider.notifier).reset();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final thumbSize = crossAxisCount == 3 ? 360 : 280;

    if (!currentSort.usesDateGrouping) {
      return RefreshIndicator(
        color: colors.accent,
        onRefresh: () => ref.read(mediaLibraryProvider.notifier).refreshMedia(),
        child: CustomScrollView(
          key: const PageStorageKey<String>('photos_timeline_scroll'),
          controller: widget.scrollController,
          scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
          physics: const ClampingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                0,
                AppDimensions.space8,
                0,
                bottomInset,
              ),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 2.0,
                  crossAxisSpacing: 2.0,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = visibleItems[index];
                    return SelectableMediaTile(
                      key: ValueKey('${item.isVideo}_${item.id}'),
                      item: item,
                      thumbnailSize: thumbSize,
                      hapticEnabled: hapticEnabled,
                      isSelectionMode: isSelectionMode,
                      isSelected: selectedUris.contains(item.contentUri),
                      onTap: () {
                        if (isSelectionMode) {
                          ref
                              .read(mediaSelectionProvider.notifier)
                              .toggle(item);
                        } else {
                          openMediaItem(
                            context,
                            item: item,
                            scopeItems: visibleItems,
                          );
                        }
                      },
                      onLongPress: () {
                        ref
                            .read(mediaSelectionProvider.notifier)
                            .enterWith(item);
                      },
                    );
                  },
                  childCount: visibleItems.length,
                  addAutomaticKeepAlives: false,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final groups = currentSort == MediaSortOption.newestFirst &&
            currentFilter.isDefault
        ? library.dateGroups
        : groupMediaByDate(
            visibleItems,
            ascending: currentSort == MediaSortOption.oldestFirst,
          );

    return RefreshIndicator(
      color: colors.accent,
      onRefresh: () => ref.read(mediaLibraryProvider.notifier).refreshMedia(),
      child: CustomScrollView(
        key: const PageStorageKey<String>('photos_timeline_scroll'),
        controller: widget.scrollController,
        scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          for (final group in groups) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.space16,
                AppDimensions.space16,
                AppDimensions.space16,
                AppDimensions.space4,
              ),
              sliver: SliverToBoxAdapter(
                child: MomentSectionHeader(
                  title: group.title,
                  trailing: Text(
                    '${group.items.length}',
                    style: typography.footnote,
                  ),
                ),
              ),
            ),
            SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 2.0,
                crossAxisSpacing: 2.0,
              ),
              delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = group.items[index];
                    final isSelected = selectedUris.contains(item.contentUri);
                    return SelectableMediaTile(
                      key: ValueKey('${item.isVideo}_${item.id}'),
                      item: item,
                      thumbnailSize: thumbSize,
                      hapticEnabled: hapticEnabled,
                      isSelectionMode: isSelectionMode,
                      isSelected: isSelected,
                      onTap: () {
                        if (isSelectionMode) {
                          ref
                              .read(mediaSelectionProvider.notifier)
                              .toggle(item);
                        } else {
                          openMediaItem(
                            context,
                            item: item,
                            scopeItems: visibleItems,
                          );
                        }
                      },
                      onLongPress: () {
                        ref
                            .read(mediaSelectionProvider.notifier)
                            .enterWith(item);
                      },
                    );
                  },
                  childCount: group.items.length,
                  addAutomaticKeepAlives: false,
                ),
              ),
            ],
          SliverPadding(
            padding: EdgeInsets.only(bottom: bottomInset),
          ),
        ],
      ),
    );
  }
}
