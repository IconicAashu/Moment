import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utilities/motion_utils.dart';
import '../../../shared/widgets/media_actions_sheet.dart';
import '../../../shared/widgets/media_info_sheet.dart';
import '../../media/domain/media_item.dart';
import '../../media/presentation/favorites_provider.dart';

/// Dedicated full-screen local video player with continuous looping,
/// play/pause, seeking, favorites, file info, and media actions.
class VideoPlayerScreen extends ConsumerStatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.video,
    @visibleForTesting this.controllerFactory,
    @visibleForTesting this.videoSurfaceBuilder,
  });

  final MediaItem video;
  final VideoPlayerController Function(Uri uri)? controllerFactory;
  final Widget Function(VideoPlayerController controller)? videoSurfaceBuilder;

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  late final VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    final uri = Uri.parse(widget.video.contentUri);
    _controller = widget.controllerFactory != null
        ? widget.controllerFactory!(uri)
        : VideoPlayerController.contentUri(uri);
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      await _controller.setLooping(true);
      if (!mounted) return;
      await _controller.play();
      if (!mounted) return;
      setState(() => _isInitialized = true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (!_isInitialized) return;
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      _controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final reduceMotion = MotionUtils.isReduceMotionEnabled(context);
    final isFavorite =
        ref.watch(favoritesProvider).contains(widget.video.contentUri);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _showControls = !_showControls),
          child: Stack(
            children: [
              Center(
                child: _hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            color: Colors.white54,
                            size: 48.0,
                          ),
                          const SizedBox(height: AppDimensions.space12),
                          Text(
                            'Unable to play this video',
                            style: typography.body.copyWith(color: Colors.white70),
                          ),
                        ],
                      )
                    : _isInitialized
                        ? AspectRatio(
                            aspectRatio: _controller.value.aspectRatio > 0
                                ? _controller.value.aspectRatio
                                : 16 / 9,
                            child: widget.videoSurfaceBuilder != null
                                ? widget.videoSurfaceBuilder!(_controller)
                                : VideoPlayer(_controller),
                          )
                        : CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: colors.accent,
                          ),
              ),
              AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: reduceMotion ? Duration.zero : MotionUtils.durationFast,
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top minimal bar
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
                                  child: Text(
                                    widget.video.displayName,
                                    style: typography.callout.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                IconButton(
                                  tooltip: isFavorite
                                      ? 'Remove from Favorites'
                                      : 'Add to Favorites',
                                  onPressed: () => ref
                                      .read(favoritesProvider.notifier)
                                      .toggleFavorite(widget.video.contentUri),
                                  icon: Icon(
                                    isFavorite
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color:
                                        isFavorite ? colors.accent : Colors.white,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'File Info',
                                  onPressed: () =>
                                      showMediaInfoSheet(context, widget.video),
                                  icon: const Icon(
                                    Icons.info_outline_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'More actions',
                                  onPressed: () => showMediaActionsSheet(
                                    context,
                                    ref,
                                    widget.video,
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
                        // Bottom playback controls
                        Padding(
                          padding: const EdgeInsets.all(AppDimensions.space16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.space12,
                              vertical: AppDimensions.space8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xB3161514),
                              borderRadius: AppDimensions.borderRadiusCard,
                              border: Border.all(
                                color: const Color(0x26FFFFFF),
                                width: 0.5,
                              ),
                            ),
                            child: ValueListenableBuilder<VideoPlayerValue>(
                              valueListenable: _controller,
                              builder: (context, value, _) {
                                final position =
                                    _isInitialized ? value.position : Duration.zero;
                                final duration = _isInitialized
                                    ? value.duration
                                    : widget.video.duration;
                                final maxMs = duration.inMilliseconds > 0
                                    ? duration.inMilliseconds.toDouble()
                                    : 1.0;
                                final posMs = position.inMilliseconds
                                    .toDouble()
                                    .clamp(0.0, maxMs);

                                return Row(
                                  children: [
                                    IconButton(
                                      tooltip: _isInitialized && value.isPlaying
                                          ? 'Pause'
                                          : 'Play',
                                      onPressed: _togglePlayPause,
                                      icon: Icon(
                                        _isInitialized && value.isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 28.0,
                                      ),
                                    ),
                                    Text(
                                      formatVideoDuration(position),
                                      style: typography.caption.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                    Expanded(
                                      child: SliderTheme(
                                        data: SliderTheme.of(context).copyWith(
                                          activeTrackColor: colors.accent,
                                          inactiveTrackColor:
                                              const Color(0x4DFFFFFF),
                                          thumbColor: colors.accent,
                                          trackHeight: 3.0,
                                        ),
                                        child: Slider(
                                          value: posMs,
                                          min: 0.0,
                                          max: maxMs,
                                          onChanged: _isInitialized
                                              ? (sliderValue) {
                                                  _controller.seekTo(
                                                    Duration(
                                                      milliseconds:
                                                          sliderValue.round(),
                                                    ),
                                                  );
                                                }
                                              : null,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      formatVideoDuration(duration),
                                      style: typography.caption.copyWith(
                                        color: const Color(0xCCFFFFFF),
                                      ),
                                    ),
                                  ],
                                );
                              },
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
      ),
    );
  }
}
