import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/media_permission_view.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/moment_app_bar.dart';
import '../../../shared/widgets/moment_button.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../../shared/widgets/moment_text_dialog.dart';
import '../../../shared/widgets/sort_filter_sheet.dart';
import '../../media/domain/custom_album.dart';
import '../../media/domain/media_item.dart';
import '../../media/domain/media_sort_filter.dart';
import '../../media/presentation/custom_albums_provider.dart';
import '../../media/presentation/media_library_provider.dart';
import '../../media/presentation/sort_filter_provider.dart';
import 'album_detail_screen.dart';

class AlbumsScreen extends ConsumerStatefulWidget {
  const AlbumsScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<AlbumsScreen> createState() => _AlbumsScreenState();
}

class _AlbumsScreenState extends ConsumerState<AlbumsScreen> {
  bool _isGrid = true;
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

  void _openAlbum(
    String title,
    List<MediaItem> items, {
    String? customAlbumId,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlbumDetailScreen(
          title: title,
          items: items,
          customAlbumId: customAlbumId,
        ),
      ),
    );
  }

  Future<void> _promptCreateAlbum() async {
    final name = await showMomentTextDialog(
      context,
      title: 'New Album',
      hintText: 'Album name',
      confirmLabel: 'Create',
    );
    if (!mounted) return;
    if (name != null && name.isNotEmpty) {
      await ref.read(customAlbumsProvider.notifier).createAlbum(name);
    }
  }

  Future<void> _showCustomAlbumMenu(CustomAlbum album) async {
    final colors = context.colors;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.drive_file_rename_outline_rounded),
              title: const Text('Rename Album'),
              onTap: () {
                Navigator.pop(sheetContext);
                _promptRenameAlbum(album);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: colors.danger),
              title: Text(
                'Delete Album',
                style: TextStyle(color: colors.danger),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                await ref
                    .read(customAlbumsProvider.notifier)
                    .deleteAlbum(album.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _promptRenameAlbum(CustomAlbum album) async {
    final newName = await showMomentTextDialog(
      context,
      title: 'Rename Album',
      initialValue: album.name,
      confirmLabel: 'Save',
    );
    if (!mounted) return;
    if (newName != null && newName.isNotEmpty) {
      await ref
          .read(customAlbumsProvider.notifier)
          .renameAlbum(album.id, newName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final library = ref.watch(mediaLibraryProvider);
    final customAlbums = ref.watch(customAlbumsProvider);
    final albumSort = ref.watch(albumsSortProvider);
    final sortedSystemAlbums = applyAlbumSort(library.albums, albumSort);
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + AppDimensions.bottomNavBarScrollClearance;

    final itemsByUri = {
      for (final item in library.items) item.contentUri: item,
    };

    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _showSeparator,
          builder: (context, showSeparator, _) {
            return MomentAppBar(
              title: 'Albums',
              subtitle: library.permissionStatus.hasAccess
                  ? '${customAlbums.length + library.albums.length} Albums'
                  : 'Folders & Collections',
              showSeparator: showSeparator,
              actions: [
                MomentIconButton(
                  tooltip: 'Sort albums',
              onPressed: () => showAlbumSortSheet(
                context,
                currentSort: albumSort,
                onSortChanged: (opt) =>
                    ref.read(albumsSortProvider.notifier).setSort(opt),
              ),
              icon: Icon(
                MomentIcons.sort,
                size: AppDimensions.iconMedium,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(width: AppDimensions.space8),
            MomentIconButton(
              tooltip: 'Create custom album',
              onPressed: _promptCreateAlbum,
              icon: Icon(
                Icons.add_rounded,
                size: AppDimensions.iconMedium,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(width: AppDimensions.space8),
            MomentIconButton(
              tooltip: _isGrid ? 'Switch to list view' : 'Switch to grid view',
              onPressed: () => setState(() => _isGrid = !_isGrid),
              icon: Icon(
                _isGrid ? MomentIcons.list : MomentIcons.grid,
                size: AppDimensions.iconMedium,
                color: colors.textPrimary,
              ),
            ),
          ],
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
                  controller: widget.scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    if (customAlbums.isNotEmpty) ...[
                      const SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppDimensions.space16,
                          AppDimensions.space12,
                          AppDimensions.space16,
                          AppDimensions.space4,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: MomentSectionHeader(title: 'My Albums'),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.space16,
                        ),
                        sliver: SliverList.separated(
                          itemCount: customAlbums.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppDimensions.space8),
                          itemBuilder: (context, index) {
                            final album = customAlbums[index];
                            final albumItems = album.itemUris
                                .map((u) => itemsByUri[u])
                                .whereType<MediaItem>()
                                .toList(growable: false);
                            return MomentCard(
                              onTap: () => _openAlbum(
                                album.name,
                                albumItems,
                                customAlbumId: album.id,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 48.0,
                                    height: 48.0,
                                    child: albumItems.isNotEmpty
                                        ? MediaThumbnail(
                                            item: albumItems.first,
                                            borderRadius: AppDimensions
                                                .borderRadiusButton,
                                            showVideoDuration: false,
                                          )
                                        : Container(
                                            decoration: BoxDecoration(
                                              color: colors.surfaceSecondary,
                                              borderRadius: AppDimensions
                                                  .borderRadiusButton,
                                            ),
                                            child: Icon(
                                              MomentIcons.albums,
                                              color: colors.accent,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: AppDimensions.space12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(album.name,
                                            style: typography.headline),
                                        Text(
                                          '${albumItems.length} items',
                                          style: typography.footnote,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Album options',
                                    onPressed: () =>
                                        _showCustomAlbumMenu(album),
                                    icon: Icon(
                                      Icons.more_horiz_rounded,
                                      color: colors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppDimensions.space20),
                      ),
                    ],
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppDimensions.space16,
                        AppDimensions.space12,
                        AppDimensions.space16,
                        AppDimensions.space4,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: MomentSectionHeader(title: 'System Albums'),
                      ),
                    ),
                    if (sortedSystemAlbums.isEmpty)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppDimensions.space16,
                          AppDimensions.space12,
                          AppDimensions.space16,
                          bottomInset,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: MomentCard(
                            child: Text(
                              library.isLoading
                                  ? 'Scanning folders...'
                                  : 'No system folders found.',
                              style: typography.subheadline,
                            ),
                          ),
                        ),
                      )
                    else if (_isGrid)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppDimensions.space16,
                          0,
                          AppDimensions.space16,
                          bottomInset,
                        ),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: AppDimensions.space12,
                            crossAxisSpacing: AppDimensions.space12,
                            childAspectRatio: 0.90,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final album = sortedSystemAlbums[index];
                              return MomentCard(
                                onTap: () =>
                                    _openAlbum(album.name, album.items),
                                padding:
                                    const EdgeInsets.all(AppDimensions.space12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: MediaThumbnail(
                                        item: album.coverItem,
                                        borderRadius:
                                            AppDimensions.borderRadiusButton,
                                        showVideoDuration: false,
                                      ),
                                    ),
                                    const SizedBox(
                                        height: AppDimensions.space12),
                                    Text(
                                      album.name,
                                      style: typography.headline,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2.0),
                                    Text(
                                      '${album.count} items',
                                      style: typography.footnote,
                                    ),
                                  ],
                                ),
                              );
                            },
                            childCount: sortedSystemAlbums.length,
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppDimensions.space16,
                          0,
                          AppDimensions.space16,
                          bottomInset,
                        ),
                        sliver: SliverList.separated(
                          itemCount: sortedSystemAlbums.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppDimensions.space12),
                          itemBuilder: (context, index) {
                            final album = sortedSystemAlbums[index];
                            return MomentCard(
                              onTap: () => _openAlbum(album.name, album.items),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 52.0,
                                    height: 52.0,
                                    child: MediaThumbnail(
                                      item: album.coverItem,
                                      borderRadius:
                                          AppDimensions.borderRadiusButton,
                                      showVideoDuration: false,
                                    ),
                                  ),
                                  const SizedBox(width: AppDimensions.space12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          album.name,
                                          style: typography.headline,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2.0),
                                        Text(
                                          '${album.count} items',
                                          style: typography.footnote,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    MomentIcons.chevronRight,
                                    size: AppDimensions.iconMedium,
                                    color: colors.textTertiary,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
