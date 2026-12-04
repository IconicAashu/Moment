import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../media/domain/media_item.dart';
import '../../media/domain/vault_item.dart';

abstract interface class VaultService {
  Future<bool> isPinConfigured();
  Future<bool> setPin(String pin);
  Future<bool> verifyPin(String pin);
  Future<bool> canUseBiometrics();
  Future<bool> authenticateBiometric();
  Future<List<VaultItem>> listVaultItems();
  Future<VaultItem?> importMedia(MediaItem item);
  Future<String?> decryptForViewing(String vaultId);
  Future<bool> exportFromVault(String vaultId);
  Future<bool> deleteVaultItem(String vaultId);
  Future<void> clearViewCache();
}

class AndroidVaultService implements VaultService {
  static const MethodChannel _channel = MethodChannel('com.moment.moment/vault');

  @override
  Future<bool> isPinConfigured() async {
    try {
      return await _channel.invokeMethod<bool>('isPinConfigured') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> setPin(String pin) async {
    try {
      return await _channel.invokeMethod<bool>('setPin', {'pin': pin}) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> verifyPin(String pin) async {
    try {
      return await _channel.invokeMethod<bool>('verifyPin', {'pin': pin}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> canUseBiometrics() async {
    try {
      return await _channel.invokeMethod<bool>('canUseBiometrics') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticateBiometric() async {
    try {
      return await _channel.invokeMethod<bool>('authenticateBiometric') ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<VaultItem>> listVaultItems() async {
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('listVaultItems');
      if (raw == null) return const [];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(VaultItem.fromMap)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<VaultItem?> importMedia(MediaItem item) async {
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        'importToVault',
        {
          'contentUri': item.contentUri,
          'displayName': item.displayName,
          'mimeType': item.mimeType,
          'isVideo': item.isVideo,
          'durationMs': item.duration.inMilliseconds,
          'width': item.width,
          'height': item.height,
        },
      );
      if (map == null) return null;
      return VaultItem.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> decryptForViewing(String vaultId) async {
    try {
      return await _channel.invokeMethod<String>('decryptForViewing', {
        'vaultId': vaultId,
      });
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> exportFromVault(String vaultId) async {
    try {
      return await _channel.invokeMethod<bool>('exportFromVault', {
            'vaultId': vaultId,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteVaultItem(String vaultId) async {
    try {
      return await _channel.invokeMethod<bool>('deleteVaultItem', {
            'vaultId': vaultId,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> clearViewCache() async {
    try {
      await _channel.invokeMethod<bool>('clearViewCache');
    } catch (_) {}
  }
}

final vaultServiceProvider = Provider<VaultService>((ref) {
  return AndroidVaultService();
});
