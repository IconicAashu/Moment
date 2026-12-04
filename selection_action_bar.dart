import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../features/media/data/media_actions_service.dart';
import '../../features/media/domain/media_item.dart';
import '../../features/media/presentation/custom_albums_provider.dart';
import '../../features/media/presentation/favorites_provider.dart';
import '../../features/media/presentation/media_library_provider.dart';
import 'moment_bottom_nav_bar.dart';
import 'moment_text_dialog.dart';

/// Floating frosted capsule action bar displayed during multi-selection mode.
class SelectionActionBar extends ConsumerWidget {
  const SelectionActionBar({
    super.key,
    required this.selectedItems,
    required this.onDone,
  });

  final List<MediaItem> selectedItems;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isDark = context.isDark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final favorites = ref.watch(favoritesProvider);
    final allFavorited = selectedItems.isNotEmpty &&
        selectedItems.every((e) => favorites.contains(e.contentUri));

    final dockBottomOffset =
        bottomInset + AppDimensions.bottomNavBarBottomMargin;
    final totalHeight = dockBottomOffset + AppDimensions.bottomNavBarHeight;
    final belowDockBlurHeight = dockBottomOffset + 28.0;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MomentBottomBlurBackdrop(
              height: belowDockBlurHeight,
              isDark: isDark,
            ),
          ),
          Positioned(
            left: AppDimensions.bottomNavBarFloatingMargin,
            right: AppDimensions.bottomNavBarFloatingMargin,
            bottom: dockBottomOffset,
            child: Container(
              height: AppDimensions.bottomNavBarHeight,
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xF01C1A19)
                    : const Color(0xF5FFFFFF),
                borderRadius: AppDimensions.borderRadiusNavBar,
                border: Border.all(
                  color: colors.navBarBorder,
                  width: 0.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.navBarShadow,
                    blurRadius: 20.0,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _ActionIconButton(
                          tooltip: 'Share',
                          icon: Icons.share_rounded,
                          color: colors.textPrimary,
                          onPressed: selectedItems.isEmpty
                              ? null
                              : () async {
                                  await ref
                                      .read(mediaActionsServiceProvider)
                                      .shareMultipleMedia(selectedItems);
                                },
                        ),
                        _ActionIconButton(
                          tooltip: allFavorited
                              ? 'Remove from Favorites'
                              : 'Add to Favorites',
                          icon: allFavorited
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color:
                              allFavorited ? colors.accent : colors.textPrimary,
                          onPressed: selectedItems.isEmpty
                              ? null
                              : () async {
                                  final notifier =
                                      ref.read(favoritesProvider.notifier);
                                  for (final item in selectedItems) {
                                    final isFav =
                                        favorites.contains(item.contentUri);
                                    if (allFavorited && isFav) {
                                      await notifier
                                          .toggleFavorite(item.contentUri);
                                    } else if (!allFavorited && !isFav) {
                                      await notifier
                                          .toggleFavorite(item.contentUri);
                                    }
                                  }
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          allFavorited
                                              ? 'Removed from Favorites'
                                              : 'Added ${selectedItems.length} to Favorites',
                                        ),
                                      ),
                                    );
                                  }
                                },
                        ),
                        _ActionIconButton(
                          tooltip: 'Add to Album',
                          icon: Icons.add_to_photos_rounded,
                          color: colors.textPrimary,
                          onPressed: selectedItems.isEmpty
                              ? null
                              : () => _addToAlbum(context, ref),
                        ),
                        _ActionIconButton(
                          tooltip: 'Move to Folder',
                          icon: Icons.drive_file_move_rounded,
                          color: colors.textPrimary,
                          onPressed: selectedItems.isEmpty
                              ? null
                              : () => _moveSelected(context, ref),
                        ),
                        _ActionIconButton(
                          tooltip: 'Delete',
                          icon: Icons.delete_outline_rounded,
                          color: colors.danger,
                          onPressed: selectedItems.isEmpty
                              ? null
                              : () => _deleteSelected(context, ref),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
  }

  Future<void> _addToAlbum(BuildContext context, WidgetRef ref) async {
    final colors = context.colors;
    final typography = context.typography;
    final albums = ref.read(customAlbumsProvider);
    final uris = selectedItems.map((e) => e.contentUri).toList(growable: false);

    final chosenAlbumId = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.space16,
              AppDimensions.space12,
              AppDimensions.space16,
              AppDimensions.space16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add to Album', style: typography.title3),
                const SizedBox(height: AppDimensions.space8),
                ListTile(
                  leading: Icon(Icons.create_new_folder_outlined,
                      color: colors.accent),
                  title: Text('Create New Album', style: typography.callout),
                  onTap: () => Navigator.pop(sheetContext, '__new__'),
                ),
                if (albums.isNotEmpty) const Divider(height: 1.0),
                ...albums.map(
                  (album) => ListTile(
                    leading: Icon(Icons.photo_album_outlined,
                        color: colors.textPrimary),
                    title: Text(album.name, style: typography.callout),
                    subtitle: Text(
                      '${album.itemUris.length} items',
                      style: typography.caption,
                    ),
                    onTap: () => Navigator.pop(sheetContext, album.id),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted || chosenAlbumId == null) return;

    String targetId = chosenAlbumId;
    String targetName = '';
    if (chosenAlbumId == '__new__') {
      final newName = await showMomentTextDialog(
        context,
        title: 'New Album',
        hintText: 'Album name',
        confirmLabel: 'Create',
      );
      if (!context.mounted || newName == null || newName.isEmpty) return;
      final created =
          await ref.read(customAlbumsProvider.notifier).createAlbum(newName);
      targetId = created.id;
      targetName = created.name;
    } else {
      targetName = albums
              .where((a) => a.id == chosenAlbumId)
              .map((a) => a.name)
              .firstOrNull ??
          'Album';
    }

    final addedCount = await ref
        .read(customAlbumsProvider.notifier)
        .addItemsToAlbum(targetId, uris);
    onDone();
    if (context.mounted) {
      final message = addedCount > 0
          ? 'Added $addedCount ${addedCount == 1 ? 'item' : 'items'} to $targetName'
          : 'Selected items are already in $targetName';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _moveSelected(BuildContext context, WidgetRef ref) async {
    final target = await showMomentTextDialog(
      context,
      title: 'Move ${selectedItems.length} Items',
      initialValue: 'MOMENT',
      hintText: 'Target folder name',
      confirmLabel: 'Move',
    );
    if (!context.mounted) return;
    if (target == null || target.isEmpty) return;

    final actions = ref.read(mediaActionsServiceProvider);
    final result = await actions.moveMultipleMedia(
      selectedItems,
      targetAlbum: target,
    );
    if (result.movedCount > 0 && context.mounted) {
      await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
    }
    onDone();
    if (context.mounted) {
      final String message;
      if (result.cancelled) {
        message = 'Move cancelled';
      } else if (result.hasFailures && result.movedCount > 0) {
        message =
            'Moved ${result.movedCount} of ${selectedItems.length} items (${result.failedUris.length} failed)';
      } else if (result.hasFailures) {
        message = 'Unable to move selected items to $target';
      } else {
        message = 'Moved ${result.movedCount} of ${selectedItems.length} items';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _deleteSelected(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move to Recently Deleted?'),
        content: Text(
          'Move ${selectedItems.length} selected item(s) to Trash?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await ref
        .read(mediaActionsServiceProvider)
        .moveToTrash(selectedItems);
    if (ok) {
      await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
      onDone();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Moved ${selectedItems.length} item(s) to Trash'),
          ),
        );
      }
    }
  }
}

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: AppDimensions.iconLarge),
    );
  }
}
