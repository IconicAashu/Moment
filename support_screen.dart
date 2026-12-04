import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../../shared/widgets/moment_setting_tile.dart';
import '../../media/data/media_actions_service.dart';

class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  static const String _email = 'aashu@hilmail.co';
  static const String _telegramUrl = 'https://t.me/VCDevlopement';
  static const String _upiId = 'iconic-aashu@ybl';

  Future<void> _launchOrCopy(
    BuildContext context,
    WidgetRef ref, {
    required String uri,
    required String copyValue,
    required String fallbackMessage,
  }) async {
    final launched =
        await ref.read(mediaActionsServiceProvider).launchExternalUri(uri);
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: copyValue));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fallbackMessage Copied to clipboard.')),
      );
    }
  }

  void _copyUpiId(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: _upiId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('UPI ID copied: $_upiId')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Text('Support', style: typography.headline),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.all(AppDimensions.space16),
        children: [
          MomentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Support & Feedback', style: typography.headline),
                const SizedBox(height: AppDimensions.space4),
                Text(
                  'Reach out for bug reports, feature requests, or support MOMENT development.',
                  style: typography.subheadline,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.space24),
          const MomentSectionHeader(title: 'Direct Channels'),
          MomentCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MomentSettingTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Email',
                  subtitle: _email,
                  onTap: () => _launchOrCopy(
                    context,
                    ref,
                    uri: 'mailto:$_email?subject=MOMENT%20Support',
                    copyValue: _email,
                    fallbackMessage: 'No email app found.',
                  ),
                  trailing: Icon(
                    MomentIcons.chevronRight,
                    size: AppDimensions.iconMedium,
                    color: colors.textTertiary,
                  ),
                ),
                const Divider(height: 1.0, indent: 62.0),
                MomentSettingTile(
                  icon: Icons.send_rounded,
                  title: 'Telegram',
                  subtitle: _telegramUrl,
                  onTap: () => _launchOrCopy(
                    context,
                    ref,
                    uri: _telegramUrl,
                    copyValue: _telegramUrl,
                    fallbackMessage: 'Unable to open Telegram.',
                  ),
                  trailing: Icon(
                    MomentIcons.chevronRight,
                    size: AppDimensions.iconMedium,
                    color: colors.textTertiary,
                  ),
                ),
                const Divider(height: 1.0, indent: 62.0),
                MomentSettingTile(
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'Support via UPI',
                  subtitle: _upiId,
                  onTap: () => _launchOrCopy(
                    context,
                    ref,
                    uri: 'upi://pay?pa=$_upiId&pn=Aashu%20Kumar&cu=INR',
                    copyValue: _upiId,
                    fallbackMessage: 'No UPI app found.',
                  ),
                  trailing: IconButton(
                    tooltip: 'Copy UPI ID',
                    onPressed: () => _copyUpiId(context),
                    icon: Icon(
                      Icons.copy_rounded,
                      size: AppDimensions.iconMedium,
                      color: colors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
