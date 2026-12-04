import 'package:flutter/foundation.dart';

@immutable
class VaultItem {
  const VaultItem({
    required this.vaultId,
    required this.displayName,
    required this.mimeType,
    required this.isVideo,
    required this.durationMs,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.dateAddedMs,
    required this.thumbPath,
  });

  final String vaultId;
  final String displayName;
  final String mimeType;
  final bool isVideo;
  final int durationMs;
  final int sizeBytes;
  final int width;
  final int height;
  final int dateAddedMs;
  final String thumbPath;

  factory VaultItem.fromMap(Map<Object?, Object?> map) {
    return VaultItem(
      vaultId: (map['vaultId'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? 'Vault Item',
      mimeType: (map['mimeType'] as String?) ?? 'image/jpeg',
      isVideo: (map['isVideo'] as bool?) ?? false,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      dateAddedMs: (map['dateAddedMs'] as num?)?.toInt() ?? 0,
      thumbPath: (map['thumbPath'] as String?) ?? '',
    );
  }
}
