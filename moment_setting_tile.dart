import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';

/// Clean Apple-style grouped list row for Settings and Explore items.
class MomentSettingTile extends StatelessWidget {
  const MomentSettingTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusCard,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppDimensions.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.space16,
            vertical: AppDimensions.space12,
          ),
          child: Row(
            children: [
              Container(
                width: 34.0,
                height: 34.0,
                decoration: BoxDecoration(
                  color: (iconColor ?? colors.accent).withValues(alpha: 0.14),
                  borderRadius: AppDimensions.borderRadiusCompact,
                ),
                child: Icon(
                  icon,
                  size: AppDimensions.iconMedium,
                  color: iconColor ?? colors.accent,
                ),
              ),
              const SizedBox(width: AppDimensions.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: typography.callout.copyWith(color: colors.textPrimary),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        subtitle!,
                        style: typography.footnote,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppDimensions.space8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
