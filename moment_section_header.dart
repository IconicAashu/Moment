import 'package:flutter/widgets.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';

/// Uppercase/clean section header for grouped lists and grids.
class MomentSectionHeader extends StatelessWidget {
  const MomentSectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(
        left: AppDimensions.space4,
        right: AppDimensions.space4,
        bottom: AppDimensions.space8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: typography.headline,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
