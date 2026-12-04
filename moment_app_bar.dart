import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';

/// Minimalist Apple-inspired header supporting large titles and optional scroll separator.
class MomentAppBar extends StatelessWidget {
  const MomentAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showSeparator = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showSeparator;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: showSeparator
            ? Border(
                bottom: BorderSide(
                  color: colors.separator,
                  width: 0.5,
                ),
              )
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.space16,
            AppDimensions.space12,
            AppDimensions.space16,
            AppDimensions.space12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: typography.largeTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppDimensions.space4),
                      Text(
                        subtitle!,
                        style: typography.subheadline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (actions != null && actions!.isNotEmpty) ...[
                const SizedBox(width: AppDimensions.space8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: actions!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
