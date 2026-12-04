import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utilities/motion_utils.dart';
import '../../../shared/widgets/media_actions_sheet.dart';
import '../../../shared/widgets/media_info_sheet.dart';
import '../../editor/presentation/photo_editor_screen.dart';
import '../../media/data/media_actions_service.dart';
import '../../media/data/media_store_repository.dart';
import '../../media/domain/media_item.dart';
import '../../media/presentation/favorites_provider.dart';

/// Full-screen photo viewer supporting pinch-to-zoom, double-tap zoom,
/// horizontal swipe navigation, favorites, edit, info, share, and actions.
class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.photos,
    required this.initialIndex,
  });

  final List<MediaItem> photos;
  final int initialIndex;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _showOverlay = true;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.photos.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final currentPhoto = widget.photos[_currentIndex];
    final reduceMotion = MotionUtils.isReduceMotionEnabled(context);
    final favorites = ref.watch(favoritesProvider);
    final isFavorite = favorites.contains(currentPhoto.contentUri);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              physics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: widget.photos.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                  _isZoomed = false;
                });
              },
              itemBuilder: (context, index) {
                return _ZoomablePhotoPage(
                  photo: widget.photos[index],
                  onSingleTap: _toggleOverlay,
                  onZoomChanged: (zoomed) {
                    if (_isZoomed != zoomed) {
                      setState(() => _isZoomed = zoomed);
                    }
                  },
                );
              },
            ),
            AnimatedOpacity(
              opacity: _showOverlay ? 1.0 : 0.0,
              duration: reduceMotion ? Duration.zero : MotionUtils.durationFast,
              child: IgnorePointer(
                ignoring: !_showOverlay,
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Minimal top overlay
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
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      currentPhoto.displayName,
                                      style: typography.callout.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${_formatPhotoDate(currentPhoto.dateTaken)}  •  ${_currentIndex + 1}/${widget.photos.length}',
                                      style: typography.caption.copyWith(
                                        color: const Color(0xCCFFFFFF),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                                    .toggleFavorite(currentPhoto.contentUri),
                                icon: Icon(
                                  isFavorite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: isFavorite ? colors.accent : Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: 'File Info',
                                onPressed: () =>
                                    showMediaInfoSheet(context, currentPhoto),
                                icon: const Icon(
                                  Icons.info_outline_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Minimal bottom action bar
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppDimensions.space16,
                          left: AppDimensions.space24,
                          right: AppDimensions.space24,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.space12,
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
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Share',
                                onPressed: () => ref
                                    .read(mediaActionsServiceProvider)
                                    .shareMedia(currentPhoto),
                                icon: const Icon(
                                  Icons.share_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          PhotoEditorScreen(photo: currentPhoto),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.tune_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                tooltip: 'More actions',
                                onPressed: () => showMediaActionsSheet(
                                  context,
                                  ref,
                                  currentPhoto,
                                  onItemRemoved: () {
                                    if (mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  },
                                ),
                                icon: const Icon(
                                  Icons.more_horiz_rounded,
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPhotoDate(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}  $hour:$minute';
  }
}

class _ZoomablePhotoPage extends StatefulWidget {
  const _ZoomablePhotoPage({
    required this.photo,
    required this.onSingleTap,
    required this.onZoomChanged,
  });

  final MediaItem photo;
  final VoidCallback onSingleTap;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhotoPage> createState() => _ZoomablePhotoPageState();
}

class _ZoomablePhotoPageState extends State<_ZoomablePhotoPage>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: MotionUtils.durationFast,
    )..addListener(() {
        if (_zoomAnimation != null) {
          _transformController.value = _zoomAnimation!.value;
          _notifyZoomState();
        }
      });
    _transformController.addListener(_notifyZoomState);
  }

  @override
  void dispose() {
    _transformController.removeListener(_notifyZoomState);
    _transformController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _notifyZoomState() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    widget.onZoomChanged(scale > 1.05);
  }

  void _handleDoubleTap() {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final Matrix4 targetMatrix;
    if (currentScale > 1.1) {
      targetMatrix = Matrix4.identity();
    } else {
      final position = _doubleTapDetails?.localPosition ?? Offset.zero;
      const double scale = 2.5;
      targetMatrix = Matrix4.identity()
        ..translateByDouble(
          -position.dx * (scale - 1),
          -position.dy * (scale - 1),
          0,
          1,
        )
        ..scaleByDouble(scale, scale, 1, 1);
    }

    _zoomAnimation = Matrix4Tween(
      begin: _transformController.value,
      end: targetMatrix,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: MotionUtils.standardCurve,
      ),
    );
    _animationController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onSingleTap,
      onDoubleTapDown: (details) => _doubleTapDetails = details,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformController,
        minScale: 1.0,
        maxScale: 5.0,
        panEnabled: true,
        scaleEnabled: true,
        child: Center(
          child: Image(
            image: ContentUriImage(widget.photo.contentUri),
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: Color(0xFFD97746),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(
                  Icons.broken_image_rounded,
                  color: Colors.white54,
                  size: 48.0,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
