import 'package:material_ui/material_ui.dart';
import '../../core/utilities/motion_utils.dart';
import '../../features/media/domain/media_item.dart';
import '../../features/viewer/presentation/photo_viewer_screen.dart';
import '../../features/viewer/presentation/video_player_screen.dart';

/// Opens [item] in the dedicated full-screen VideoPlayerScreen or PhotoViewerScreen
/// with a smooth fade-and-scale transition that respects Reduce Motion.
void openMediaItem(
  BuildContext context, {
  required MediaItem item,
  required List<MediaItem> scopeItems,
}) {
  final Widget destination;
  if (item.isVideo) {
    destination = VideoPlayerScreen(video: item);
  } else {
    final photos = scopeItems.where((m) => !m.isVideo).toList(growable: false);
    final initialIndex = photos.indexOf(item);
    destination = PhotoViewerScreen(
      photos: photos.isEmpty ? [item] : photos,
      initialIndex: initialIndex >= 0 ? initialIndex : 0,
    );
  }

  final reduceMotion = MotionUtils.isReduceMotionEnabled(context);
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
      reverseTransitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => destination,
      transitionsBuilder: (_, animation, _, child) {
        if (reduceMotion) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}
