import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/moment_app_bar.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../../shared/widgets/moment_logo.dart';
import '../../../shared/widgets/moment_section_header.dart';
import '../../../shared/widgets/moment_setting_tile.dart';
import '../../media/data/media_actions_service.dart';
import '../../media/data/media_store_repository.dart';
import '../../media/domain/media_info.dart';
import '../../media/domain/media_permission_status.dart';
import '../../media/presentation/media_library_provider.dart';
import '../../vault/presentation/vault_screen.dart';
import 'about_developer_screen.dart';
import 'support_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final ValueNotifier<bool> _showSeparator = ValueNotifier<bool>(false);
  int _thumbCacheBytes = 0;
  ({String versionName, int versionCode}) _versionInfo =
      (versionName: '1.0.0', versionCode: 1);

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
    Future.microtask(_loadDiagnostics);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _showSeparator.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrolled =
        widget.scrollController.hasClients && widget.scrollController.offset > 4;
    if (scrolled != _showSeparator.value) {
      _showSeparator.value = scrolled;
    }
  }

  Future<void> _loadDiagnostics() async {
    final cacheBytes = await ref
        .read(mediaStoreRepositoryProvider)
        .getThumbnailCacheSizeBytes();
    final version =
        await ref.read(mediaActionsServiceProvider).getAppVersionInfo();
    if (!mounted) return;
    setState(() {
      _thumbCacheBytes = cacheBytes;
      _versionInfo = version;
    });
  }

  Future<void> _clearCache() async {
    final ok =
        await ref.read(mediaStoreRepositoryProvider).clearThumbnailCache();
    await _loadDiagnostics();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Thumbnail cache cleared' : 'Unable to clear thumbnail cache',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final themeMode = ref.watch(themeModeProvider);
    final amoledDark = ref.watch(amoledDarkProvider);
    final reduceMotion = ref.watch(reduceMotionOverrideProvider) ?? false;
    final gridColumns = ref.watch(gridDensityProvider);
    final hapticEnabled = ref.watch(hapticFeedbackProvider);
    final library = ref.watch(mediaLibraryProvider);
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + AppDimensions.bottomNavBarScrollClearance;

    final totalMediaBytes = library.items.fold<int>(
      0,
      (sum, item) => sum + item.sizeBytes,
    );
    final permissionLabel = switch (library.permissionStatus) {
      MediaPermissionStatus.granted => 'Full Media Access',
      MediaPermissionStatus.limited => 'Selected Photos Only',
      MediaPermissionStatus.denied => 'Permission Denied',
      MediaPermissionStatus.permanentlyDenied => 'Permanently Denied',
      MediaPermissionStatus.notDetermined => 'Not Requested',
    };

    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _showSeparator,
          builder: (context, showSeparator, _) {
            return MomentAppBar(
              title: 'Settings',
              subtitle: 'Appearance & Preferences',
              showSeparator: showSeparator,
            );
          },
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('settings_main_scroll'),
            controller: widget.scrollController,
            physics: const ClampingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              AppDimensions.space16,
              AppDimensions.space12,
              AppDimensions.space16,
              bottomInset,
            ),
            children: [
              const MomentSectionHeader(title: 'Appearance'),
              MomentCard(
                padding: const EdgeInsets.all(AppDimensions.space12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: ThemeMode.values.map((mode) {
                        final selected = themeMode == mode;
                        final label = switch (mode) {
                          ThemeMode.system => 'System',
                          ThemeMode.light => 'Light',
                          ThemeMode.dark => 'Dark',
                        };
                        final icon = switch (mode) {
                          ThemeMode.system => MomentIcons.contrast,
                          ThemeMode.light => MomentIcons.sun,
                          ThemeMode.dark => MomentIcons.moon,
                        };
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(mode),
                              child: Container(
                                height: AppDimensions.minTouchTarget,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppDimensions.space4,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? colors.accent
                                      : colors.surfaceSecondary,
                                  borderRadius: AppDimensions.borderRadiusButton,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        icon,
                                        size: AppDimensions.iconSmall,
                                        color: selected
                                            ? Colors.white
                                            : colors.textPrimary,
                                      ),
                                      const SizedBox(width: 6.0),
                                      Text(
                                        label,
                                        style: typography.footnote.copyWith(
                                          color: selected
                                              ? Colors.white
                                              : colors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppDimensions.space12),
                    const Divider(height: 1.0),
                    MomentSettingTile(
                      icon: MomentIcons.moon,
                      title: 'True AMOLED Dark Mode',
                      subtitle: amoledDark
                          ? 'Pure #000000 black canvas'
                          : 'Warm charcoal #161514 canvas',
                      trailing: Switch.adaptive(
                        value: amoledDark,
                        activeTrackColor: colors.accent,
                        onChanged: (value) => ref
                            .read(amoledDarkProvider.notifier)
                            .setAmoled(value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.space24),
              const MomentSectionHeader(title: 'Gallery & Interaction'),
              MomentCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    MomentSettingTile(
                      icon: MomentIcons.grid,
                      title: 'Gallery Grid Density',
                      subtitle: '$gridColumns columns in Photos timeline',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [3, 4].map((cols) {
                          final active = gridColumns == cols;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6.0),
                            child: GestureDetector(
                              onTap: () => ref
                                  .read(gridDensityProvider.notifier)
                                  .setColumns(cols),
                              child: Container(
                                width: 34.0,
                                height: 30.0,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active
                                      ? colors.accent
                                      : colors.surfaceSecondary,
                                  borderRadius:
                                      AppDimensions.borderRadiusCompact,
                                ),
                                child: Text(
                                  '$cols',
                                  style: typography.footnote.copyWith(
                                    color: active
                                        ? Colors.white
                                        : colors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: Icons.vibration_rounded,
                      title: 'Haptic Feedback',
                      subtitle: 'Tactile response on navigation & selection',
                      trailing: Switch.adaptive(
                        value: hapticEnabled,
                        activeTrackColor: colors.accent,
                        onChanged: (value) => ref
                            .read(hapticFeedbackProvider.notifier)
                            .setEnabled(value),
                      ),
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: MomentIcons.motion,
                      title: 'Reduce Motion',
                      subtitle: 'Minimize spring and scale transitions',
                      trailing: Switch.adaptive(
                        value: reduceMotion,
                        activeTrackColor: colors.accent,
                        onChanged: (value) => ref
                            .read(reduceMotionOverrideProvider.notifier)
                            .setOverride(value),
                      ),
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: MomentIcons.recent,
                      title: 'On This Day Memories',
                      subtitle: 'Show yearly photo & video memories in Explore',
                      trailing: Switch.adaptive(
                        value: ref.watch(memoriesEnabledProvider),
                        activeTrackColor: colors.accent,
                        onChanged: (value) => ref
                            .read(memoriesEnabledProvider.notifier)
                            .setEnabled(value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.space24),
              const MomentSectionHeader(title: 'Storage & Privacy'),
              MomentCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    MomentSettingTile(
                      icon: MomentIcons.storage,
                      title: 'Storage Usage',
                      subtitle:
                          '${library.items.length} items (${formatFileSize(totalMediaBytes)}) • Cache ${formatFileSize(_thumbCacheBytes)}',
                      onTap: _loadDiagnostics,
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: Icons.cleaning_services_rounded,
                      title: 'Clear Thumbnail Cache',
                      subtitle:
                          'Currently using ${formatFileSize(_thumbCacheBytes)}',
                      onTap: _clearCache,
                      trailing: Icon(
                        MomentIcons.chevronRight,
                        size: AppDimensions.iconMedium,
                        color: colors.textTertiary,
                      ),
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: Icons.admin_panel_settings_rounded,
                      title: 'Android Permissions',
                      subtitle: permissionLabel,
                      onTap: () => ref
                          .read(mediaLibraryProvider.notifier)
                          .openAppSettings(),
                      trailing: Icon(
                        MomentIcons.chevronRight,
                        size: AppDimensions.iconMedium,
                        color: colors.textTertiary,
                      ),
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: Icons.lock_rounded,
                      title: 'Privacy & Vault',
                      subtitle: 'AES-256 encrypted hidden media',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VaultScreen(),
                          ),
                        );
                      },
                      trailing: Icon(
                        MomentIcons.chevronRight,
                        size: AppDimensions.iconMedium,
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.space24),
              const MomentSectionHeader(title: 'Support & About'),
              MomentCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    MomentSettingTile(
                      icon: Icons.volunteer_activism_rounded,
                      title: 'Support',
                      subtitle: 'Email, Telegram & UPI',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SupportScreen(),
                          ),
                        );
                      },
                      trailing: Icon(
                        MomentIcons.chevronRight,
                        size: AppDimensions.iconMedium,
                        color: colors.textTertiary,
                      ),
                    ),
                    const Divider(height: 1.0, indent: 62.0),
                    MomentSettingTile(
                      icon: Icons.person_outline_rounded,
                      title: 'About Developer',
                      subtitle: 'Aashu Kumar • MOMENT',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AboutDeveloperScreen(
                              versionName: _versionInfo.versionName,
                              versionCode: _versionInfo.versionCode,
                            ),
                          ),
                        );
                      },
                      trailing: Icon(
                        MomentIcons.chevronRight,
                        size: AppDimensions.iconMedium,
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.space24),
              const MomentSectionHeader(title: 'About Application'),
              _AboutApplicationCard(
                fallbackVersionName: _versionInfo.versionName,
                fallbackVersionCode: _versionInfo.versionCode,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutApplicationCard extends ConsumerWidget {
  const _AboutApplicationCard({
    required this.fallbackVersionName,
    required this.fallbackVersionCode,
  });

  static const String _releasesUrl =
      'https://github.com/IconicAashu/Moment/releases';

  final String fallbackVersionName;
  final int fallbackVersionCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final typography = context.typography;

    return MomentCard(
      padding: const EdgeInsets.all(AppDimensions.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const MomentLogo(size: 44.0),
              const SizedBox(width: AppDimensions.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MOMENT',
                      style: typography.headline.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      'Version $fallbackVersionName (Build $fallbackVersionCode)',
                      style: typography.footnote.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.space12),
          Text(
            'Download the latest version from GitHub Releases. Updates are installed manually.',
            style: typography.footnote.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.space12),
          SizedBox(
            height: 44.0,
            child: FilledButton.icon(
              onPressed: () async {
                final opened = await ref
                    .read(mediaActionsServiceProvider)
                    .launchExternalUri(_releasesUrl);
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Unable to open GitHub Releases on this device.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 18.0),
              label: const Text('Get Latest Version'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusButton,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
