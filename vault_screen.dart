import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/moment_icons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../shared/widgets/media_thumbnail.dart';
import '../../../shared/widgets/moment_button.dart';
import '../../../shared/widgets/moment_card.dart';
import '../../media/domain/vault_item.dart';
import '../../media/presentation/media_library_provider.dart';
import '../data/vault_service.dart';

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen>
    with WidgetsBindingObserver {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  late final VaultService _vaultService;
  bool _checking = true;
  bool _pinConfigured = false;
  bool _canUseBiometrics = false;
  bool _unlocked = false;
  String? _errorText;
  List<VaultItem> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _vaultService = ref.read(vaultServiceProvider);
    _initVault();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        _unlocked) {
      _lockVault();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vaultService.clearViewCache();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _initVault() async {
    final vault = ref.read(vaultServiceProvider);
    final configured = await vault.isPinConfigured();
    final biometrics = await vault.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _pinConfigured = configured;
      _canUseBiometrics = biometrics;
      _checking = false;
    });
  }

  Future<void> _setupPin() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();
    if (pin.length < 4) {
      setState(() => _errorText = 'PIN must be at least 4 digits');
      return;
    }
    if (pin != confirm) {
      setState(() => _errorText = 'PINs do not match');
      return;
    }
    final ok = await ref.read(vaultServiceProvider).setPin(pin);
    if (!mounted) return;
    if (ok) {
      _pinController.clear();
      _confirmPinController.clear();
      await _unlockAndLoad();
    } else {
      setState(() => _errorText = 'Unable to save PIN');
    }
  }

  Future<void> _verifyPin() async {
    final pin = _pinController.text.trim();
    final ok = await ref.read(vaultServiceProvider).verifyPin(pin);
    if (!mounted) return;
    if (ok) {
      _pinController.clear();
      await _unlockAndLoad();
    } else {
      setState(() => _errorText = 'Incorrect PIN');
    }
  }

  Future<void> _unlockWithBiometrics() async {
    final ok = await ref.read(vaultServiceProvider).authenticateBiometric();
    if (!mounted) return;
    if (ok) {
      await _unlockAndLoad();
    } else {
      setState(() => _errorText = 'Biometric authentication cancelled or failed');
    }
  }

  Future<void> _unlockAndLoad() async {
    final items = await ref.read(vaultServiceProvider).listVaultItems();
    if (!mounted) return;
    setState(() {
      _pinConfigured = true;
      _unlocked = true;
      _errorText = null;
      _items = items;
    });
  }

  Future<void> _lockVault() async {
    if (mounted) {
      setState(() {
        _unlocked = false;
        _items = const [];
      });
    }
    PaintingBinding.instance.imageCache.clear();
    await ref.read(vaultServiceProvider).clearViewCache();
  }

  Future<void> _openImportSheet() async {
    final media = ref.read(mediaLibraryProvider).items;
    final colors = context.colors;
    final typography = context.typography;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppDimensions.space16),
                  child: Text(
                    'Import to Private Vault',
                    style: typography.title3,
                  ),
                ),
                Expanded(
                  child: media.isEmpty
                      ? Center(
                          child: Text(
                            'No gallery media available to import.',
                            style: typography.subheadline,
                          ),
                        )
                      : GridView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.all(AppDimensions.space16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: AppDimensions.space4,
                            crossAxisSpacing: AppDimensions.space4,
                          ),
                          itemCount: media.length,
                          itemBuilder: (_, index) {
                            final item = media[index];
                            return GestureDetector(
                              onTap: () async {
                                Navigator.pop(sheetContext);
                                final imported = await ref
                                    .read(vaultServiceProvider)
                                    .importMedia(item);
                                if (imported != null) {
                                  await ref
                                      .read(mediaLibraryProvider.notifier)
                                      .refreshMedia(silent: true);
                                  await _unlockAndLoad();
                                }
                              },
                              child: MediaThumbnail(item: item),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openVaultItem(VaultItem item) async {
    final vault = ref.read(vaultServiceProvider);
    final path = await vault.decryptForViewing(item.vaultId);
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.displayName, style: context.typography.title3),
                const SizedBox(height: AppDimensions.space16),
                if (path != null && !item.isVideo)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280.0),
                    child: ClipRRect(
                      borderRadius: AppDimensions.borderRadiusCard,
                      child: Image.file(File(path), fit: BoxFit.contain),
                    ),
                  )
                else
                  Container(
                    height: 120.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.colors.surfaceSecondary,
                      borderRadius: AppDimensions.borderRadiusCard,
                    ),
                    child: Icon(
                      item.isVideo ? MomentIcons.video : MomentIcons.photos,
                      size: 48.0,
                      color: context.colors.accent,
                    ),
                  ),
                const SizedBox(height: AppDimensions.space20),
                MomentButton(
                  label: 'Export & Restore to Gallery',
                  isFullWidth: true,
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    final ok = await vault.exportFromVault(item.vaultId);
                    if (ok) {
                      await ref
                          .read(mediaLibraryProvider.notifier)
                          .refreshMedia(silent: true);
                      await _unlockAndLoad();
                    }
                  },
                ),
                const SizedBox(height: AppDimensions.space8),
                MomentButton(
                  label: 'Delete Permanently',
                  isFullWidth: true,
                  variant: MomentButtonVariant.secondary,
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await vault.deleteVaultItem(item.vaultId);
                    await _unlockAndLoad();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        title: Text('Private Vault', style: typography.headline),
        actions: [
          if (_unlocked) ...[
            IconButton(
              tooltip: 'Import media',
              onPressed: _openImportSheet,
              icon: const Icon(Icons.add_rounded),
            ),
            IconButton(
              tooltip: 'Lock vault',
              onPressed: _lockVault,
              icon: const Icon(Icons.lock_rounded),
            ),
          ],
        ],
      ),
      body: _checking
          ? Center(child: CircularProgressIndicator(color: colors.accent))
          : !_unlocked
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppDimensions.space24),
                    child: MomentCard(
                      padding: const EdgeInsets.all(AppDimensions.space24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_rounded,
                            size: AppDimensions.iconXLarge,
                            color: colors.accent,
                          ),
                          const SizedBox(height: AppDimensions.space12),
                          Text(
                            _pinConfigured
                                ? 'Unlock Private Vault'
                                : 'Set Vault PIN',
                            style: typography.title3,
                          ),
                          const SizedBox(height: AppDimensions.space8),
                          Text(
                            _pinConfigured
                                ? 'Enter your PIN or use biometrics to view AES-256 encrypted media.'
                                : 'Create a PIN (4+ digits) to encrypt and hide private photos and videos.',
                            style: typography.subheadline,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDimensions.space16),
                          TextField(
                            controller: _pinController,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'PIN',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          if (!_pinConfigured) ...[
                            const SizedBox(height: AppDimensions.space12),
                            TextField(
                              controller: _confirmPinController,
                              obscureText: true,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Confirm PIN',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                          if (_errorText != null) ...[
                            const SizedBox(height: AppDimensions.space8),
                            Text(
                              _errorText!,
                              style: typography.footnote
                                  .copyWith(color: colors.danger),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.space16),
                          MomentButton(
                            label: _pinConfigured ? 'Unlock' : 'Create PIN',
                            isFullWidth: true,
                            onPressed: _pinConfigured ? _verifyPin : _setupPin,
                          ),
                          if (_pinConfigured && _canUseBiometrics) ...[
                            const SizedBox(height: AppDimensions.space8),
                            MomentButton(
                              label: 'Use Biometrics',
                              isFullWidth: true,
                              variant: MomentButtonVariant.secondary,
                              onPressed: _unlockWithBiometrics,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              : _items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.space24),
                        child: MomentCard(
                          padding: const EdgeInsets.all(AppDimensions.space24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: AppDimensions.iconXLarge,
                                color: colors.accent,
                              ),
                              const SizedBox(height: AppDimensions.space12),
                              Text('Vault is Empty', style: typography.title3),
                              const SizedBox(height: AppDimensions.space8),
                              Text(
                                'Import photos or videos to encrypt them in app-private storage and hide them from the gallery.',
                                style: typography.subheadline,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppDimensions.space16),
                              MomentButton(
                                label: 'Import Media',
                                isFullWidth: true,
                                onPressed: _openImportSheet,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(AppDimensions.space16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: AppDimensions.space4,
                        crossAxisSpacing: AppDimensions.space4,
                      ),
                      itemCount: _items.length,
                      itemBuilder: (_, index) {
                        final item = _items[index];
                        final hasThumb = item.thumbPath.isNotEmpty &&
                            File(item.thumbPath).existsSync();
                        return GestureDetector(
                          onTap: () => _openVaultItem(item),
                          child: ClipRRect(
                            borderRadius: AppDimensions.borderRadiusCompact,
                            child: Container(
                              color: colors.surfaceSecondary,
                              child: hasThumb
                                  ? Image.file(
                                      File(item.thumbPath),
                                      fit: BoxFit.cover,
                                    )
                                  : Icon(
                                      item.isVideo
                                          ? MomentIcons.video
                                          : MomentIcons.photos,
                                      color: colors.textTertiary,
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
