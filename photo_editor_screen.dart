import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../media/data/media_actions_service.dart';
import '../../media/data/media_store_repository.dart';
import '../../media/domain/media_item.dart';
import '../../media/presentation/media_library_provider.dart';

enum _CropAspect {
  original('Free'),
  square('1:1'),
  fourThree('4:3'),
  sixteenNine('16:9');

  const _CropAspect(this.label);
  final String label;
}

/// Non-destructive Photo Editor supporting Crop, Rotate, Flip,
/// Brightness, Contrast, and saving a new edited copy to MediaStore.
class PhotoEditorScreen extends ConsumerStatefulWidget {
  const PhotoEditorScreen({super.key, required this.photo});

  final MediaItem photo;

  @override
  ConsumerState<PhotoEditorScreen> createState() => _PhotoEditorScreenState();
}

class _PhotoEditorScreenState extends ConsumerState<PhotoEditorScreen> {
  int _rotationDegrees = 0;
  bool _flipH = false;
  bool _flipV = false;
  double _brightness = 0.0; // -0.5 .. 0.5
  double _contrast = 1.0; // 0.5 .. 1.8
  _CropAspect _cropAspect = _CropAspect.original;
  bool _isSaving = false;

  (double, double, double, double) _computeNormalizedCrop() {
    final ratio = widget.photo.aspectRatio;
    switch (_cropAspect) {
      case _CropAspect.original:
        return (0.0, 0.0, 1.0, 1.0);
      case _CropAspect.square:
        if (ratio >= 1.0) {
          final w = 1.0 / ratio;
          return ((1.0 - w) / 2, 0.0, w, 1.0);
        } else {
          final h = ratio;
          return (0.0, (1.0 - h) / 2, 1.0, h);
        }
      case _CropAspect.fourThree:
        const target = 4.0 / 3.0;
        if (ratio >= target) {
          final w = target / ratio;
          return ((1.0 - w) / 2, 0.0, w, 1.0);
        } else {
          final h = ratio / target;
          return (0.0, (1.0 - h) / 2, 1.0, h);
        }
      case _CropAspect.sixteenNine:
        const target = 16.0 / 9.0;
        if (ratio >= target) {
          final w = target / ratio;
          return ((1.0 - w) / 2, 0.0, w, 1.0);
        } else {
          final h = ratio / target;
          return (0.0, (1.0 - h) / 2, 1.0, h);
        }
    }
  }

  List<double> _buildColorMatrix() {
    final c = _contrast;
    final b = _brightness * 255.0;
    final t = (-0.5 * c + 0.5) * 255.0 + b;
    return [
      c, 0, 0, 0, t,
      0, c, 0, 0, t,
      0, 0, c, 0, t,
      0, 0, 0, 1, 0,
    ];
  }

  Future<void> _saveCopy() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final crop = _computeNormalizedCrop();
    final savedUri = await ref.read(mediaActionsServiceProvider).saveEditedCopy(
          item: widget.photo,
          rotationDegrees: _rotationDegrees,
          flipHorizontal: _flipH,
          flipVertical: _flipV,
          brightness: _brightness,
          contrast: _contrast,
          cropLeft: crop.$1,
          cropTop: crop.$2,
          cropWidth: crop.$3,
          cropHeight: crop.$4,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (savedUri != null) {
      await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved edited copy to MOMENT Edited')),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save edited copy')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final crop = _computeNormalizedCrop();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'Edit Photo',
          style: typography.headline.copyWith(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveCopy,
            child: _isSaving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: colors.accent,
                    ),
                  )
                : Text(
                    'Save Copy',
                    style: typography.callout.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.space16),
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.center,
                    widthFactor: crop.$3,
                    heightFactor: crop.$4,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..rotateZ(_rotationDegrees * math.pi / 180.0)
                        ..scaleByDouble(_flipH ? -1.0 : 1.0, _flipV ? -1.0 : 1.0, 1.0, 1.0),
                      child: ColorFiltered(
                        colorFilter: ColorFilter.matrix(_buildColorMatrix()),
                        child: Image(
                          image: ContentUriImage(widget.photo.contentUri),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            color: const Color(0xFF161514),
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.space16,
              AppDimensions.space12,
              AppDimensions.space16,
              AppDimensions.space16,
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Transform & Crop bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        tooltip: 'Rotate 90°',
                        onPressed: () => setState(
                          () => _rotationDegrees = (_rotationDegrees + 90) % 360,
                        ),
                        icon: const Icon(
                          Icons.rotate_right_rounded,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Flip Horizontal',
                        onPressed: () => setState(() => _flipH = !_flipH),
                        icon: Icon(
                          Icons.flip_rounded,
                          color: _flipH ? colors.accent : Colors.white,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Flip Vertical',
                        onPressed: () => setState(() => _flipV = !_flipV),
                        icon: RotatedBox(
                          quarterTurns: 1,
                          child: Icon(
                            Icons.flip_rounded,
                            color: _flipV ? colors.accent : Colors.white,
                          ),
                        ),
                      ),
                      ..._CropAspect.values.map((aspect) {
                        final selected = aspect == _cropAspect;
                        return GestureDetector(
                          onTap: () => setState(() => _cropAspect = aspect),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10.0,
                              vertical: 6.0,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? colors.accent
                                  : const Color(0xFF2A2724),
                              borderRadius: AppDimensions.borderRadiusCompact,
                            ),
                            child: Text(
                              aspect.label,
                              style: typography.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.space8),
                  _AdjustmentSlider(
                    label: 'Brightness',
                    value: _brightness,
                    min: -0.5,
                    max: 0.5,
                    accent: colors.accent,
                    onChanged: (v) => setState(() => _brightness = v),
                  ),
                  _AdjustmentSlider(
                    label: 'Contrast',
                    value: _contrast,
                    min: 0.5,
                    max: 1.8,
                    accent: colors.accent,
                    onChanged: (v) => setState(() => _contrast = v),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdjustmentSlider extends StatelessWidget {
  const _AdjustmentSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 76.0,
          child: Text(
            label,
            style: context.typography.caption.copyWith(color: Colors.white70),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              inactiveTrackColor: Colors.white24,
              thumbColor: accent,
              trackHeight: 2.5,
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
