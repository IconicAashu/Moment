import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/selectable_media_tile.dart';
import '../../media/presentation/custom_albums_provider.dart';
import '../../media/presentation/media_library_provider.dart';

/// Multi-select gallery picker for adding device photos/videos to a custom album
/// without duplicating underlying MediaStore files.
class AlbumPhotoPickerScreen extends ConsumerStatefulWidget {
  const AlbumPhotoPickerScreen({
    super.key,
    required this.albumId,
    required this.albumName,
  });

  final String albumId;
  final String albumName;

  @override
  ConsumerState<AlbumPhotoPickerScreen> createState() =>
      _AlbumPhotoPickerScreenState();
}

class _AlbumPhotoPickerScreenState
    extends ConsumerState<AlbumPhotoPickerScreen> {
  final Set<String> _selectedUris = {};
  bool _isSaving = false;

  void _toggleUri(String uri) {
    setState(() {
      if (!_selectedUris.add(uri)) {
        _selectedUris.remove(uri);
      }
    });
  }

  Future<void> _confirmAdd() async {
    if (_selectedUris.isEmpty || _isSaving) return;
    setState(() => _isSaving = true);

    final addedCount = await ref
        .read(customAlbumsProvider.notifier)
        .addItemsToAlbum(widget.albumId, _selectedUris.toList(growable: false));

    if (!mounted) return;
    Navigator.of(context).pop(addedCount);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final library = ref.watch(mediaLibraryProvider);
    final customAlbums = ref.watch(customAlbumsProvider);
    final album = customAlbums.where((a) => a.id == widget.albumId).firstOrNull;
    final existingUris = album?.itemUris.toSet() ?? const <String>{};

    final allItems = library.items;
    final availableCount =
        allItems.where((i) => !existingUris.contains(i.contentUri)).length;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedUris.isEmpty
                  ? 'Add to ${widget.albumName}'
                  : '${_selectedUris.length} Selected',
              style: typography.headline,
            ),
            Text(
              _selectedUris.isEmpty
                  ? '$availableCount available'
                  : 'Tap to select or deselect',
              style: typography.caption,
            ),
          ],
        ),
        actions: [
          if (_selectedUris.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _selectedUris.clear()),
              child: Text(
                'Clear',
                style: typography.callout.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: allItems.isEmpty
          ? Center(
              child: Text(
                'No photos or videos found on device',
                style: typography.subheadline,
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(
                0,
                AppDimensions.space8,
                0,
                AppDimensions.space24,
              ),
              physics: const ClampingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 2.0,
                crossAxisSpacing: 2.0,
              ),
              itemCount: allItems.length,
              itemBuilder: (context, index) {
                final item = allItems[index];
                final alreadyInAlbum = existingUris.contains(item.contentUri);
                if (alreadyInAlbum) {
                  return ClipRRect(
                    borderRadius: AppDimensions.borderRadiusCompact,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: 0.45,
                          child: MediaThumbnail(
                            item: item,
                            borderRadius: AppDimensions.borderRadiusCompact,
                          ),
                        ),
                        Positioned(
                          right: 6.0,
                          top: 6.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.0,
                              vertical: 2.0,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.68),
                              borderRadius: AppDimensions.borderRadiusCompact,
                            ),
                            child: Text(
                              'Added',
                              style: typography.caption.copyWith(
                                color: Colors.white,
                                fontSize: 10.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return SelectableMediaTile(
                  key: ValueKey('picker_${item.isVideo}_${item.id}'),
                  item: item,
                  hapticEnabled: true,
                  isSelectionMode: true,
                  isSelected: _selectedUris.contains(item.contentUri),
                  onTap: () => _toggleUri(item.contentUri),
                  onLongPress: () => _toggleUri(item.contentUri),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.space16,
            AppDimensions.space12,
            AppDimensions.space16,
            AppDimensions.space12,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              top: BorderSide(color: colors.separator, width: 0.5),
            ),
          ),
          child: SizedBox(
            height: 48.0,
            child: FilledButton(
              onPressed:
                  _selectedUris.isEmpty || _isSaving ? null : _confirmAdd,
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: colors.surfaceSecondary,
                disabledForegroundColor: colors.textTertiary,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusButton,
                ),
              ),
              child: Text(
                _selectedUris.isEmpty
                    ? 'Add to Album'
                    : 'Add to Album (${_selectedUris.length})',
                style: typography.callout.copyWith(
                  color: _selectedUris.isEmpty
                      ? colors.textTertiary
                      : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
