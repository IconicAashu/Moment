import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_logo.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../../shared/widgets/moment_setting_tile.dart';
import '../../media/data/media_actions_service.dart';

class AboutDeveloperScreen extends ConsumerWidget {
  const AboutDeveloperScreen({
    super.key,
    required this.versionName,
    required this.versionCode,
  });

  final String versionName;
  final int versionCode;

  static const String _email = 'aashu@hilmail.co';
  static const String _telegramUrl = 'https://t.me/VCDevlopement';
  static const String _githubUrl = 'https://github.com/IconicAashu';
  static const String _repoUrl = 'https://github.com/IconicAashu/Moment';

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Text('About Developer', style: typography.headline),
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
                Row(
                  children: [
                    const MomentLogo(size: 52.0),
                    const SizedBox(width: AppDimensions.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MOMENT', style: typography.title3),
                          Text(
                            'Version $versionName (Build $versionCode)',
                            style: typography.footnote,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.space12),
                Text(
                  'Offline-first Android gallery built with Flutter and native Android MediaStore, featuring an encrypted Private Vault and zero online dependencies.',
                  style: typography.subheadline,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.space24),
          const MomentSectionHeader(title: 'Developer'),
          MomentCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MomentSettingTile(
                  icon: Icons.person_outline_rounded,
                  title: 'Aashu Kumar',
                  subtitle:
                      'Android & Flutter developer building minimalist offline-first applications.',
                  iconColor: colors.accentSecondary,
                ),
                const Divider(height: 1.0, indent: 62.0),
                MomentSettingTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Email',
                  subtitle: _email,
                  onTap: () => _launchOrCopy(
                    context,
                    ref,
                    uri: 'mailto:$_email?subject=MOMENT%20Feedback',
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
                  icon: Icons.code_rounded,
                  title: 'GitHub',
                  subtitle: _githubUrl,
                  onTap: () => _launchOrCopy(
                    context,
                    ref,
                    uri: _githubUrl,
                    copyValue: _githubUrl,
                    fallbackMessage: 'Unable to open browser.',
                  ),
                  trailing: Icon(
                    MomentIcons.chevronRight,
                    size: AppDimensions.iconMedium,
                    color: colors.textTertiary,
                  ),
                ),
                const Divider(height: 1.0, indent: 62.0),
                MomentSettingTile(
                  icon: Icons.folder_open_rounded,
                  title: 'GitHub Repository',
                  subtitle: _repoUrl,
                  onTap: () => _launchOrCopy(
                    context,
                    ref,
                    uri: _repoUrl,
                    copyValue: _repoUrl,
                    fallbackMessage: 'Unable to open browser.',
                  ),
                  trailing: Icon(
                    MomentIcons.chevronRight,
                    size: AppDimensions.iconMedium,
                    color: colors.textTertiary,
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
