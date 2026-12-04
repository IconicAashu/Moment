import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/media_opener.dart';
import '../../../shared/widgets/media_permission_view.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/moment_app_bar.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../../shared/widgets/moment_setting_tile.dart';
import '../../albums/presentation/album_detail_screen.dart';
import '../../duplicates/presentation/duplicate_finder_screen.dart';
import '../../media/domain/media_item.dart';
import '../../media/domain/smart_collections.dart';
import '../../media/presentation/favorites_provider.dart';
import '../../media/presentation/media_library_provider.dart';
import '../../memories/domain/memories_engine.dart';
import '../../memories/presentation/memories_screen.dart';
import '../../trash/presentation/trash_screen.dart';
import '../../vault/presentation/vault_screen.dart';

enum ExploreSearchFilter {
  all('All'),
  photos('Photos'),
  videos('Videos'),
  favorites('Favorites'),
  screenshots('Screenshots');

  const ExploreSearchFilter(this.label);
  final String label;
}

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final TextEditingController _queryController = TextEditingController();
  ExploreSearchFilter _selectedFilter = ExploreSearchFilter.all;
  String _query = '';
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
    _queryController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrolled =
        widget.scrollController.hasClients && widget.scrollController.offset > 4;
    if (scrolled != _showSeparator.value) {
      _showSeparator.value = scrolled;
    }
  }

  void _openCollection(String title, List<MediaItem> items) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlbumDetailScreen(title: title, items: items),
      ),
    );
  }

  List<MediaItem> _filterItems(
    List<MediaItem> allItems,
    Set<String> favoriteUris,
  ) {
    final q = _query.trim().toLowerCase();
    return allItems.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        ExploreSearchFilter.all => true,
        ExploreSearchFilter.photos => !item.isVideo,
        ExploreSearchFilter.videos => item.isVideo,
        ExploreSearchFilter.favorites => favoriteUris.contains(item.contentUri),
        ExploreSearchFilter.screenshots => item.isScreenshot,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return item.displayName.toLowerCase().contains(q) ||
          item.bucketName.toLowerCase().contains(q);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final library = ref.watch(mediaLibraryProvider);
    final favoriteUris = ref.watch(favoritesProvider);
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + AppDimensions.bottomNavBarScrollClearance;

    final isSearchingOrFiltering =
        _query.trim().isNotEmpty || _selectedFilter != ExploreSearchFilter.all;
    final searchResults = isSearchingOrFiltering
        ? _filterItems(library.items, favoriteUris)
        : const <MediaItem>[];

    final smartCollections = buildSmartCollections(
      allItems: library.items,
      favoriteUris: favoriteUris,
    );
    final memoriesEnabled = ref.watch(memoriesEnabledProvider);
    final memoryGroups = memoriesEnabled
        ? buildOnThisDayMemories(library.items)
        : const <MemoryYearGroup>[];

    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _showSeparator,
          builder: (context, showSeparator, _) {
            return MomentAppBar(
              title: 'Explore',
              subtitle: 'Search, Collections & Vault',
              showSeparator: showSeparator,
            );
          },
        ),
        Expanded(
          child: !library.permissionStatus.hasAccess
              ? MediaPermissionView(
                  status: library.permissionStatus,
                  onRequestPermission: () =>
                      ref.read(mediaLibraryProvider.notifier).requestPermission(),
                  onOpenSettings: () =>
                      ref.read(mediaLibraryProvider.notifier).openAppSettings(),
                )
              : CustomScrollView(
                  key: const PageStorageKey<String>('explore_scroll'),
                  controller: widget.scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.space16,
                        AppDimensions.space12,
                        AppDimensions.space16,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Offline Search Field
                            Container(
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: AppDimensions.borderRadiusButton,
                                border: Border.all(
                                  color: colors.separator,
                                  width: 0.5,
                                ),
                              ),
                              child: TextField(
                                controller: _queryController,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                                style: typography.body,
                                decoration: InputDecoration(
                                  hintText: 'Search photos, videos, or folders',
                                  hintStyle: typography.subheadline,
                                  border: InputBorder.none,
                                  prefixIcon: Icon(
                                    MomentIcons.search,
                                    size: AppDimensions.iconMedium,
                                    color: colors.textTertiary,
                                  ),
                                  suffixIcon: _query.isNotEmpty
                                      ? IconButton(
                                          tooltip: 'Clear search',
                                          onPressed: () {
                                            _queryController.clear();
                                            setState(() => _query = '');
                                          },
                                          icon: Icon(
                                            MomentIcons.close,
                                            size: AppDimensions.iconMedium,
                                            color: colors.textSecondary,
                                          ),
                                        )
                                      : null,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppDimensions.space16,
                                    vertical: AppDimensions.space12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.space12),
                            // Filter Chips
                            SizedBox(
                              height: 38.0,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: ExploreSearchFilter.values.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: AppDimensions.space8),
                                itemBuilder: (context, index) {
                                  final filter =
                                      ExploreSearchFilter.values[index];
                                  final selected = filter == _selectedFilter;
                                  return ChoiceChip(
                                    label: Text(
                                      filter.label,
                                      style: typography.footnote.copyWith(
                                        color: selected
                                            ? Colors.white
                                            : colors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    selected: selected,
                                    onSelected: (_) =>
                                        setState(() => _selectedFilter = filter),
                                    selectedColor: colors.accent,
                                    backgroundColor: colors.surface,
                                    side: BorderSide(
                                      color: selected
                                          ? colors.accent
                                          : colors.separator,
                                      width: 0.5,
                                    ),
                                    shape: const StadiumBorder(),
                                    showCheckmark: false,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: AppDimensions.space20),
                          ],
                        ),
                      ),
                    ),
                    if (isSearchingOrFiltering) ...[
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.space16,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: MomentSectionHeader(
                            title: 'Results',
                            trailing: Text(
                              '${searchResults.length}',
                              style: typography.footnote,
                            ),
                          ),
                        ),
                      ),
                      if (searchResults.isEmpty)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            AppDimensions.space16,
                            0,
                            AppDimensions.space16,
                            AppDimensions.space24,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: MomentCard(
                              child: Text(
                                _query.isEmpty
                                    ? 'No matching local media found.'
                                    : 'No media matches "$_query".',
                                style: typography.subheadline,
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppDimensions.space16,
                            0,
                            AppDimensions.space16,
                            AppDimensions.space24,
                          ),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: AppDimensions.space4,
                              crossAxisSpacing: AppDimensions.space4,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final item = searchResults[index];
                                return GestureDetector(
                                  onTap: () => openMediaItem(
                                    context,
                                    item: item,
                                    scopeItems: searchResults,
                                  ),
                                  child: MediaThumbnail(
                                    key: ValueKey('${item.isVideo}_${item.id}'),
                                    item: item,
                                  ),
                                );
                              },
                              childCount: searchResults.length,
                              addAutomaticKeepAlives: false,
                            ),
                          ),
                        ),
                    ],
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppDimensions.space16,
                        0,
                        AppDimensions.space16,
                        bottomInset,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (memoriesEnabled) ...[
                            const MomentSectionHeader(title: 'Memories'),
                            MomentCard(
                              padding: EdgeInsets.zero,
                              child: MomentSettingTile(
                                icon: MomentIcons.recent,
                                title: 'On This Day',
                                subtitle: memoryGroups.isEmpty
                                    ? 'No memories for ${formatMonthDay(DateTime.now())}'
                                    : '${memoryGroups.fold<int>(0, (s, g) => s + g.items.length)} items across ${memoryGroups.length} year(s)',
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const MemoriesScreen(),
                                    ),
                                  );
                                },
                                trailing: Icon(
                                  MomentIcons.chevronRight,
                                  size: AppDimensions.iconMedium,
                                  color: colors.textTertiary,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.space24),
                          ],
                          const MomentSectionHeader(title: 'Smart Collections'),
                          MomentCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: List.generate(smartCollections.length,
                                  (index) {
                                final entry = smartCollections[index];
                                return Column(
                                  children: [
                                    MomentSettingTile(
                                      icon: entry.icon,
                                      title: entry.title,
                                      subtitle: entry.subtitle,
                                      onTap: () => _openCollection(
                                        entry.title,
                                        entry.items,
                                      ),
                                      trailing: Icon(
                                        MomentIcons.chevronRight,
                                        size: AppDimensions.iconMedium,
                                        color: colors.textTertiary,
                                      ),
                                    ),
                                    if (index < smartCollections.length - 1)
                                      const Divider(height: 1.0, indent: 62.0),
                                  ],
                                );
                              }),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.space24),
                          const MomentSectionHeader(title: 'Utilities'),
                          MomentCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                MomentSettingTile(
                                  icon: Icons.filter_none_rounded,
                                  title: 'Duplicate Finder',
                                  subtitle: 'Find exact & visually similar media',
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const DuplicateFinderScreen(),
                                      ),
                                    );
                                  },
                                  trailing: Icon(
                                    MomentIcons.chevronRight,
                                    size: AppDimensions.iconMedium,
                                    color: colors.textTertiary,
                                  ),
                                ),
                                const Divider(height: 1.0, indent: 62.0),
                                MomentSettingTile(
                                  icon: Icons.lock_rounded,
                                  title: 'Private Vault',
                                  subtitle: 'AES-256 encrypted hidden media',
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const VaultScreen(),
                                      ),
                                    );
                                  },
                                  trailing: Icon(
                                    MomentIcons.chevronRight,
                                    size: AppDimensions.iconMedium,
                                    color: colors.textTertiary,
                                  ),
                                ),
                                const Divider(height: 1.0, indent: 62.0),
                                MomentSettingTile(
                                  icon: Icons.delete_outline_rounded,
                                  title: 'Recently Deleted',
                                  subtitle:
                                      'Restore or permanently delete items',
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const TrashScreen(),
                                      ),
                                    );
                                  },
                                  trailing: Icon(
                                    MomentIcons.chevronRight,
                                    size: AppDimensions.iconMedium,
                                    color: colors.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
