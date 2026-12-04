import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/media_opener.dart';
import '../../../shared/widgets/selectable_media_tile.dart';
import '../../../shared/widgets/selection_action_bar.dart';
import '../../../shared/widgets/sort_filter_sheet.dart';
import '../../media/domain/media_item.dart';
import '../../media/domain/media_sort_filter.dart';
import '../../media/presentation/custom_albums_provider.dart';
import '../../media/presentation/favorites_provider.dart';
import '../../media/presentation/media_library_provider.dart';
import 'album_photo_picker_screen.dart';

/// Displays all media items inside a selected album or curated collection,
/// with independent sort/filter and long-press multi-selection support.
class AlbumDetailScreen extends ConsumerStatefulWidget {
  const AlbumDetailScreen({
    super.key,
    required this.title,
    required this.items,
    this.customAlbumId,
  });

  final String title;
  final List<MediaItem> items;
  final String? customAlbumId;

  @override
  ConsumerState<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends ConsumerState<AlbumDetailScreen> {
  final Set<String> _selectedUris = {};
  MediaSortOption _sortOption = MediaSortOption.newestFirst;
  MediaFilterConfig _filterConfig = const MediaFilterConfig();

  bool get _isSelectionMode => _selectedUris.isNotEmpty;

  void _toggleItem(MediaItem item) {
    setState(() {
      if (!_selectedUris.add(item.contentUri)) {
        _selectedUris.remove(item.contentUri);
      }
    });
  }

  void _enterSelection(MediaItem item) {
    setState(() {
      _selectedUris
        ..clear()
        ..add(item.contentUri);
    });
  }

  Future<void> _openAddPhotosPicker(
    BuildContext context,
    String albumId,
    String albumName,
  ) async {
    final addedCount = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => AlbumPhotoPickerScreen(
          albumId: albumId,
          albumName: albumName,
        ),
      ),
    );
    if (!context.mounted || addedCount == null || addedCount <= 0) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added $addedCount ${addedCount == 1 ? 'item' : 'items'} to $albumName',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hapticEnabled = ref.watch(hapticFeedbackProvider);
    final favorites = ref.watch(favoritesProvider);

    final customAlbumId = widget.customAlbumId;
    List<MediaItem> sourceItems = widget.items;
    String displayTitle = widget.title;

    if (customAlbumId != null) {
      final customAlbums = ref.watch(customAlbumsProvider);
      final album =
          customAlbums.where((a) => a.id == customAlbumId).firstOrNull;
      if (album != null) {
        displayTitle = album.name;
        final libraryItems = ref.watch(mediaLibraryProvider).items;
        final byUri = {for (final i in libraryItems) i.contentUri: i};
        sourceItems = album.itemUris
            .map((u) => byUri[u])
            .whereType<MediaItem>()
            .toList(growable: false);
      }
    }

    final visibleItems = applyMediaSort(
      applyMediaFilter(sourceItems, _filterConfig, favorites),
      _sortOption,
    );

    final allSelected = visibleItems.isNotEmpty &&
        _selectedUris.length >= visibleItems.length;
    final selectedItems = visibleItems
        .where((e) => _selectedUris.contains(e.contentUri))
        .toList(growable: false);

    return PopScope(
      canPop: !_isSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelectionMode) {
          setState(() => _selectedUris.clear());
        }
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          foregroundColor: colors.textPrimary,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isSelectionMode
                    ? '${_selectedUris.length} Selected'
                    : displayTitle,
                style: typography.headline,
              ),
              Text(
                _isSelectionMode
                    ? 'Tap to select or deselect'
                    : '${visibleItems.length} Items',
                style: typography.caption,
              ),
            ],
          ),
          actions: _isSelectionMode
              ? [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (allSelected) {
                          _selectedUris.clear();
                        } else {
                          _selectedUris
                            ..clear()
                            ..addAll(visibleItems.map((e) => e.contentUri));
                        }
                      });
                    },
                    child: Text(
                      allSelected ? 'None' : 'Select All',
                      style: typography.callout.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cancel selection',
                    onPressed: () => setState(() => _selectedUris.clear()),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ]
              : [
                  if (customAlbumId != null)
                    IconButton(
                      tooltip: 'Add Photos',
                      onPressed: () => _openAddPhotosPicker(
                        context,
                        customAlbumId,
                        displayTitle,
                      ),
                      icon: Icon(
                        Icons.add_photo_alternate_outlined,
                        color: colors.textPrimary,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Sort & Filter',
                    onPressed: () => showMediaSortFilterSheet(
                      context,
                      currentSort: _sortOption,
                      currentFilter: _filterConfig,
                      onSortChanged: (opt) =>
                          setState(() => _sortOption = opt),
                      onFilterTypeChanged: (type) => setState(
                        () => _filterConfig =
                            _filterConfig.copyWith(filterType: type),
                      ),
                      onDateRangeChanged: (range) => setState(
                        () => _filterConfig = range == null
                            ? _filterConfig.copyWith(clearDateRange: true)
                            : _filterConfig.copyWith(dateRange: range),
                      ),
                      onReset: () => setState(() {
                        _sortOption = MediaSortOption.newestFirst;
                        _filterConfig = const MediaFilterConfig();
                      }),
                    ),
                    icon: Icon(
                      MomentIcons.sort,
                      color: (!_filterConfig.isDefault ||
                              _sortOption != MediaSortOption.newestFirst)
                          ? colors.accent
                          : colors.textPrimary,
                    ),
                  ),
                ],
        ),
        body: visibleItems.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'No media items in $displayTitle',
                      style: typography.subheadline,
                    ),
                    if (customAlbumId != null) ...[
                      const SizedBox(height: AppDimensions.space16),
                      FilledButton.icon(
                        onPressed: () => _openAddPhotosPicker(
                          context,
                          customAlbumId,
                          displayTitle,
                        ),
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Add Photos'),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusButton,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            : GridView.builder(
                padding: EdgeInsets.fromLTRB(
                  0,
                  AppDimensions.space8,
                  0,
                  _isSelectionMode
                      ? AppDimensions.bottomNavBarScrollClearance
                      : AppDimensions.space24,
                ),
                physics: const ClampingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 2.0,
                  crossAxisSpacing: 2.0,
                ),
                itemCount: visibleItems.length,
                itemBuilder: (context, index) {
                  final item = visibleItems[index];
                  return SelectableMediaTile(
                    key: ValueKey('${item.isVideo}_${item.id}'),
                    item: item,
                    hapticEnabled: hapticEnabled,
                    isSelectionMode: _isSelectionMode,
                    isSelected: _selectedUris.contains(item.contentUri),
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleItem(item);
                      } else {
                        openMediaItem(
                          context,
                          item: item,
                          scopeItems: visibleItems,
                        );
                      }
                    },
                    onLongPress: () => _enterSelection(item),
                  );
                },
              ),
        bottomNavigationBar: _isSelectionMode
            ? SelectionActionBar(
                selectedItems: selectedItems,
                onDone: () => setState(() => _selectedUris.clear()),
              )
            : null,
      ),
    );
  }
}
