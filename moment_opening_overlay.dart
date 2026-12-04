import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/utilities/motion_utils.dart';
import 'moment_logo.dart';

/// Choreographed cold-launch opening animation (~900ms).
///
/// Animates the logo and wordmark as a single composited group using GPU
/// [FadeTransition], [ScaleTransition], and [SlideTransition] over a seamless
/// full-screen theme canvas, avoiding nested [Opacity] saveLayers or
/// border-clipping artifacts.
class MomentOpeningOverlay extends ConsumerStatefulWidget {
  const MomentOpeningOverlay({
    super.key,
    required this.onCompleted,
  });

  final VoidCallback onCompleted;

  @override
  ConsumerState<MomentOpeningOverlay> createState() =>
      _MomentOpeningOverlayState();
}

class _MomentOpeningOverlayState extends ConsumerState<MomentOpeningOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _contentOpacity;
  late final Animation<double> _contentScale;
  late final Animation<Offset> _contentSlide;
  late final Animation<double> _overlayOpacity;

  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _contentOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutCubic),
      ),
    );

    _contentScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.56, curve: Curves.easeOutCubic),
      ),
    );

    _contentSlide = Tween<Offset>(
      begin: const Offset(0.0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.52, curve: Curves.easeOutCubic),
      ),
    );

    _overlayOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.70, 1.0, curve: Curves.easeInOutCubic),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onCompleted();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduceMotion = MotionUtils.isReduceMotionEnabled(
      context,
      ref.read(reduceMotionOverrideProvider),
    );
    if (reduceMotion) {
      _controller.duration = const Duration(milliseconds: 150);
      _controller.value = 0.70;
      _controller.forward();
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return IgnorePointer(
      child: FadeTransition(
        opacity: _overlayOpacity,
        child: ColoredBox(
          color: colors.background,
          child: Center(
            child: FadeTransition(
              opacity: _contentOpacity,
              child: SlideTransition(
                position: _contentSlide,
                child: ScaleTransition(
                  scale: _contentScale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const MomentLogo(
                        size: 88.0,
                        showShadow: false,
                      ),
                      const SizedBox(height: AppDimensions.space16),
                      Text(
                        'MOMENT',
                        style: typography.title2.copyWith(
                          color: colors.textPrimary,
                          letterSpacing: 4.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
