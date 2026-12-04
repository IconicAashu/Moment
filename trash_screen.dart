import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/moment_button.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../media/data/media_actions_service.dart';
import '../../media/domain/media_item.dart';
import '../../media/presentation/media_library_provider.dart';

class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  List<MediaItem> _trashed = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTrash();
  }

  Future<void> _loadTrash() async {
    setState(() => _loading = true);
    final items =
        await ref.read(mediaActionsServiceProvider).queryTrashedMedia();
    if (!mounted) return;
    setState(() {
      _trashed = items;
      _loading = false;
    });
  }

  Future<void> _restoreItem(MediaItem item) async {
    final ok =
        await ref.read(mediaActionsServiceProvider).restoreFromTrash([item]);
    if (!mounted) return;
    if (ok) {
      await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
      if (!mounted) return;
      await _loadTrash();
    }
  }

  Future<void> _confirmPermanentDelete(List<MediaItem> targets) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Permanently?'),
        content: Text(
          targets.length == 1
              ? 'This item will be permanently removed from your device.'
              : '${targets.length} items will be permanently removed from your device.',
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
    if (!mounted || confirmed != true) return;

    final ok =
        await ref.read(mediaActionsServiceProvider).deletePermanently(targets);
    if (!mounted) return;
    if (ok) {
      await _loadTrash();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Text('Recently Deleted', style: typography.headline),
        actions: [
          if (_trashed.isNotEmpty)
            TextButton(
              onPressed: () => _confirmPermanentDelete(_trashed),
              child: Text(
                'Empty',
                style: typography.callout.copyWith(color: colors.danger),
              ),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: colors.accent))
          : _trashed.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.space24),
                    child: MomentCard(
                      padding: const EdgeInsets.all(AppDimensions.space24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: AppDimensions.iconXLarge,
                            color: colors.accent,
                          ),
                          const SizedBox(height: AppDimensions.space12),
                          Text('Trash is Empty', style: typography.title3),
                          const SizedBox(height: AppDimensions.space8),
                          Text(
                            'Deleted photos and videos appear here before permanent removal.',
                            style: typography.subheadline,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(AppDimensions.space16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: AppDimensions.space4,
                    crossAxisSpacing: AppDimensions.space4,
                  ),
                  itemCount: _trashed.length,
                  itemBuilder: (_, index) {
                    final item = _trashed[index];
                    return GestureDetector(
                      onTap: () async {
                        await showModalBottomSheet<void>(
                          context: context,
                          backgroundColor: colors.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(AppDimensions.radiusSheet),
                            ),
                          ),
                          builder: (sheetContext) => SafeArea(
                            child: Padding(
                              padding:
                                  const EdgeInsets.all(AppDimensions.space24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(item.displayName,
                                      style: typography.title3),
                                  const SizedBox(height: AppDimensions.space16),
                                  MomentButton(
                                    label: 'Restore to Gallery',
                                    isFullWidth: true,
                                    onPressed: () {
                                      Navigator.pop(sheetContext);
                                      _restoreItem(item);
                                    },
                                  ),
                                  const SizedBox(height: AppDimensions.space8),
                                  MomentButton(
                                    label: 'Delete Permanently',
                                    isFullWidth: true,
                                    variant: MomentButtonVariant.secondary,
                                    onPressed: () {
                                      Navigator.pop(sheetContext);
                                      _confirmPermanentDelete([item]);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      child: MediaThumbnail(item: item),
                    );
                  },
                ),
    );
  }
}
