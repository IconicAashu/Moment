import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/moment_icons.dart';
import '../../core/theme/theme_extensions.dart';
import '../../features/media/data/media_store_repository.dart';
import '../../features/media/domain/media_item.dart';

/// Asynchronous, disk-and-memory-cached thumbnail tile for photos and videos.
/// Reads synchronous memory cache hits in initState to avoid unnecessary rebuilds.
class MediaThumbnail extends ConsumerStatefulWidget {
  const MediaThumbnail({
    super.key,
    required this.item,
    this.borderRadius = AppDimensions.borderRadiusCompact,
    this.thumbnailSize = 360,
    this.showVideoDuration = true,
  });

  final MediaItem item;
  final BorderRadius borderRadius;
  final int thumbnailSize;
  final bool showVideoDuration;

  @override
  ConsumerState<MediaThumbnail> createState() => _MediaThumbnailState();
}

class _MediaThumbnailState extends ConsumerState<MediaThumbnail> {
  String? _thumbPath;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _resolveThumbnail();
  }

  @override
  void didUpdateWidget(covariant MediaThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item ||
        oldWidget.thumbnailSize != widget.thumbnailSize) {
      _resolveThumbnail();
    }
  }

  void _resolveThumbnail() {
    final repo = ref.read(mediaStoreRepositoryProvider);
    final cached = repo.getCachedThumbnailPath(
      widget.item,
      size: widget.thumbnailSize,
    );
    if (cached != null) {
      _thumbPath = cached.isEmpty ? null : cached;
      _isLoading = false;
      return;
    }
    _thumbPath = null;
    _isLoading = true;
    _loadAsync();
  }

  Future<void> _loadAsync() async {
    final repo = ref.read(mediaStoreRepositoryProvider);
    final requestedItem = widget.item;
    final path = await repo.getThumbnailPath(
      requestedItem,
      size: widget.thumbnailSize,
    );
    if (!mounted || widget.item != requestedItem) return;
    if (_thumbPath != path || _isLoading) {
      setState(() {
        _thumbPath = path;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final tile = ColoredBox(
      color: colors.surfaceSecondary,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_thumbPath != null)
            Image.file(
              File(_thumbPath!),
              fit: BoxFit.cover,
              cacheWidth: widget.thumbnailSize,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded || frame != null) {
                  return child;
                }
                return ColoredBox(color: colors.surfaceSecondary);
              },
              errorBuilder: (_, _, _) => _Placeholder(isLoading: false),
            )
          else
            _Placeholder(isLoading: _isLoading),
          if (widget.item.isVideo && widget.showVideoDuration)
            Positioned(
              right: AppDimensions.space4,
              bottom: AppDimensions.space4,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 2.0,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xB3000000),
                  borderRadius: AppDimensions.borderRadiusCompact,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      MomentIcons.video,
                      size: 11.0,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 3.0),
                    Text(
                      formatVideoDuration(widget.item.duration),
                      style: typography.caption.copyWith(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.borderRadius == BorderRadius.zero) {
      return tile;
    }
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: tile,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.surfaceSecondary,
      child: isLoading
          ? const SizedBox.shrink()
          : Center(
              child: Icon(
                MomentIcons.camera,
                size: AppDimensions.iconMedium,
                color: colors.textTertiary,
              ),
            ),
    );
  }
}
