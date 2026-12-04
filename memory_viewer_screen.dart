import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../media/data/media_actions_service.dart';
import '../../media/data/media_store_repository.dart';
import '../../media/domain/media_item.dart';
import '../../media/presentation/favorites_provider.dart';
import '../../viewer/presentation/video_player_screen.dart';

/// Immersive full-screen Memories viewer supporting swiping across both
/// photos and videos, video playback, share, and favorite actions.
class MemoryViewerScreen extends ConsumerStatefulWidget {
  const MemoryViewerScreen({
    super.key,
    required this.title,
    required this.items,
    required this.initialIndex,
  });

  final String title;
  final List<MediaItem> items;
  final int initialIndex;

  @override
  ConsumerState<MemoryViewerScreen> createState() => _MemoryViewerScreenState();
}

class _MemoryViewerScreenState extends ConsumerState<MemoryViewerScreen> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final current = widget.items[_currentIndex];
    final isFavorite = ref.watch(favoritesProvider).contains(current.contentUri);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.items.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                final item = widget.items[index];
                if (item.isVideo) {
                  return Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => VideoPlayerScreen(video: item),
                          ),
                        );
                      },
                      child: AspectRatio(
                        aspectRatio: item.aspectRatio,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            MediaThumbnail(
                              item: item,
                              thumbnailSize: 600,
                              showVideoDuration: false,
                            ),
                            Center(
                              child: Container(
                                width: 64.0,
                                height: 64.0,
                                decoration: const BoxDecoration(
                                  color: Color(0xB3161514),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 36.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 4.0,
                  child: Center(
                    child: Image(
                      image: ContentUriImage(item.contentUri),
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.broken_image_rounded,
                        color: Colors.white54,
                        size: 48.0,
                      ),
                    ),
                  ),
                );
              },
            ),
            SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.space12,
                      vertical: AppDimensions.space8,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.space8,
                        vertical: AppDimensions.space4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x99161514),
                        borderRadius: AppDimensions.borderRadiusPill,
                        border: Border.all(
                          color: const Color(0x26FFFFFF),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Back',
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.title,
                                  style: typography.callout.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${_currentIndex + 1} / ${widget.items.length}',
                                  style: typography.caption.copyWith(
                                    color: const Color(0xCCFFFFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: isFavorite
                                ? 'Remove from Favorites'
                                : 'Add to Favorites',
                            onPressed: () => ref
                                .read(favoritesProvider.notifier)
                                .toggleFavorite(current.contentUri),
                            icon: Icon(
                              isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: isFavorite ? colors.accent : Colors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Share',
                            onPressed: () => ref
                                .read(mediaActionsServiceProvider)
                                .shareMedia(current),
                            icon: const Icon(
                              Icons.share_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
