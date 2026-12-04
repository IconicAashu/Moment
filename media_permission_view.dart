import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/moment_icons.dart';
import '../../core/theme/theme_extensions.dart';
import '../../features/media/domain/media_permission_status.dart';
import 'moment_button.dart';
import 'moment_card.dart';

/// Clean permission prompt for denied / not-determined / permanently-denied states.
class MediaPermissionView extends StatelessWidget {
  const MediaPermissionView({
    super.key,
    required this.status,
    required this.onRequestPermission,
    required this.onOpenSettings,
  });

  final MediaPermissionStatus status;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isPermanent = status == MediaPermissionStatus.permanentlyDenied;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.space24,
          AppDimensions.space24,
          AppDimensions.space24,
          AppDimensions.bottomNavBarScrollClearance,
        ),
        child: MomentCard(
          padding: const EdgeInsets.all(AppDimensions.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56.0,
                height: 56.0,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.14),
                  borderRadius: AppDimensions.borderRadiusCard,
                ),
                child: Icon(
                  MomentIcons.photos,
                  size: AppDimensions.iconXLarge,
                  color: colors.accent,
                ),
              ),
              const SizedBox(height: AppDimensions.space16),
              Text(
                isPermanent ? 'Media Access Required' : 'Access Your Photos & Videos',
                style: typography.title3,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.space8),
              Text(
                isPermanent
                    ? 'Storage permission was permanently denied. Enable Photos & Videos access in Android Settings to view your local library.'
                    : 'MOMENT reads your local photos and videos directly from Android MediaStore. Everything stays 100% offline on your device.',
                style: typography.subheadline,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.space20),
              MomentButton(
                label: isPermanent ? 'Open Settings' : 'Allow Media Access',
                isFullWidth: true,
                onPressed: isPermanent ? onOpenSettings : onRequestPermission,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
