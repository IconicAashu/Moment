import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/moment_icons.dart';
import '../../core/theme/theme_extensions.dart';
import '../../features/media/data/media_actions_service.dart';
import '../../features/media/domain/media_item.dart';
import '../../features/media/presentation/custom_albums_provider.dart';
import '../../features/media/presentation/media_library_provider.dart';
import '../../features/vault/data/vault_service.dart';
import 'media_info_sheet.dart';
import 'moment_setting_tile.dart';
import 'moment_text_dialog.dart';

/// Shows full media action sheet (Share, Rename, Copy, Move, Add to Album,
/// Wallpaper, Move to Private Vault, Delete to Trash, Info).
Future<void> showMediaActionsSheet(
  BuildContext context,
  WidgetRef ref,
  MediaItem item, {
  VoidCallback? onItemRemoved,
}) {
  final colors = context.colors;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppDimensions.radiusSheet),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.space12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MomentSettingTile(
                icon: Icons.share_rounded,
                title: 'Share',
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await ref.read(mediaActionsServiceProvider).shareMedia(item);
                },
              ),
              MomentSettingTile(
                icon: MomentIcons.info,
                title: 'File Information',
                onTap: () {
                  Navigator.pop(sheetContext);
                  showMediaInfoSheet(context, item);
                },
              ),
              MomentSettingTile(
                icon: Icons.drive_file_rename_outline_rounded,
                title: 'Rename',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _promptRename(context, ref, item);
                },
              ),
              MomentSettingTile(
                icon: Icons.copy_rounded,
                title: 'Copy to Folder',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _promptTargetAlbum(context, ref, item, isMove: false);
                },
              ),
              MomentSettingTile(
                icon: Icons.drive_file_move_rounded,
                title: 'Move to Folder',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _promptTargetAlbum(context, ref, item, isMove: true);
                },
              ),
              MomentSettingTile(
                icon: MomentIcons.albums,
                title: 'Add to Custom Album',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _promptAddToCustomAlbum(context, ref, item);
                },
              ),
              if (!item.isVideo)
                MomentSettingTile(
                  icon: Icons.wallpaper_rounded,
                  title: 'Set as Wallpaper',
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final ok = await ref
                        .read(mediaActionsServiceProvider)
                        .setWallpaper(item);
                    if (context.mounted) {
                      _showToast(
                        context,
                        ok ? 'Wallpaper updated' : 'Unable to set wallpaper',
                      );
                    }
                  },
                ),
              MomentSettingTile(
                icon: Icons.lock_rounded,
                title: 'Move to Private Vault',
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await _moveToVault(context, ref, item, onItemRemoved);
                },
              ),
              Divider(color: colors.separator, height: 1.0),
              MomentSettingTile(
                icon: Icons.delete_outline_rounded,
                title: 'Move to Trash',
                iconColor: colors.danger,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final ok = await ref
                      .read(mediaActionsServiceProvider)
                      .moveToTrash([item]);
                  if (ok) {
                    await ref
                        .read(mediaLibraryProvider.notifier)
                        .refreshMedia(silent: true);
                    onItemRemoved?.call();
                    if (context.mounted) {
                      _showToast(context, 'Moved to Recently Deleted');
                    }
                  }
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _moveToVault(
  BuildContext context,
  WidgetRef ref,
  MediaItem item,
  VoidCallback? onItemRemoved,
) async {
  final vault = ref.read(vaultServiceProvider);
  final hasPin = await vault.isPinConfigured();
  if (!hasPin) {
    if (context.mounted) {
      _showToast(
        context,
        'Set up a Private Vault PIN in Explore -> Private Vault first.',
      );
    }
    return;
  }

  final imported = await vault.importMedia(item);
  if (imported != null) {
    await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
    onItemRemoved?.call();
    if (context.mounted) {
      _showToast(context, 'Moved to Private Vault');
    }
  } else if (context.mounted) {
    _showToast(context, 'Unable to move item to Vault');
  }
}

Future<void> _promptRename(
  BuildContext context,
  WidgetRef ref,
  MediaItem item,
) async {
  final newName = await showMomentTextDialog(
    context,
    title: 'Rename',
    initialValue: item.displayName,
    hintText: 'Filename',
    confirmLabel: 'Rename',
  );
  if (!context.mounted) return;

  if (newName == null || newName.isEmpty || newName == item.displayName) return;
  final ok = await ref
      .read(mediaActionsServiceProvider)
      .renameMedia(item, newName: newName);
  if (ok && context.mounted) {
    await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
  }
  if (context.mounted) {
    _showToast(context, ok ? 'Renamed to $newName' : 'Rename failed');
  }
}

Future<void> _promptTargetAlbum(
  BuildContext context,
  WidgetRef ref,
  MediaItem item, {
  required bool isMove,
}) async {
  final target = await showMomentTextDialog(
    context,
    title: isMove ? 'Move to Folder' : 'Copy to Folder',
    initialValue: 'MOMENT',
    hintText: 'Folder name (e.g. Travel)',
    confirmLabel: isMove ? 'Move' : 'Copy',
  );
  if (!context.mounted) return;

  if (target == null || target.isEmpty) return;
  final actions = ref.read(mediaActionsServiceProvider);
  final ok = isMove
      ? await actions.moveMedia(item, targetAlbum: target)
      : await actions.copyMedia(item, targetAlbum: target);
  if (ok && context.mounted) {
    await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
  }
  if (context.mounted) {
    _showToast(
      context,
      ok
          ? (isMove ? 'Moved to $target' : 'Copied to $target')
          : 'Operation failed',
    );
  }
}

Future<void> _promptAddToCustomAlbum(
  BuildContext context,
  WidgetRef ref,
  MediaItem item,
) async {
  final albums = ref.read(customAlbumsProvider);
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
          Padding(
            padding: const EdgeInsets.all(AppDimensions.space16),
            child: Text('Add to Custom Album', style: context.typography.title3),
          ),
          if (albums.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppDimensions.space16),
              child: Text(
                'No custom albums yet. Create one in the Albums tab.',
                style: context.typography.subheadline,
              ),
            )
          else
            ...albums.map(
              (album) => MomentSettingTile(
                icon: MomentIcons.albums,
                title: album.name,
                subtitle: '${album.itemUris.length} items',
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await ref
                      .read(customAlbumsProvider.notifier)
                      .addMediaToAlbum(album.id, item.contentUri);
                  if (context.mounted) {
                    _showToast(context, 'Added to ${album.name}');
                  }
                },
              ),
            ),
          const SizedBox(height: AppDimensions.space12),
        ],
      ),
    ),
  );
}

void _showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
