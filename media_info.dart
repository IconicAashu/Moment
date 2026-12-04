import 'package:flutter/foundation.dart';

@immutable
class MediaInfo {
  const MediaInfo({
    this.latitude,
    this.longitude,
    this.cameraModel,
    this.dateTimeOriginal,
    required this.dateCreated,
    required this.dateModified,
  });

  final double? latitude;
  final double? longitude;
  final String? cameraModel;
  final String? dateTimeOriginal;
  final DateTime dateCreated;
  final DateTime dateModified;

  bool get hasLocation => latitude != null && longitude != null;

  factory MediaInfo.fromMap(Map<Object?, Object?> map) {
    final createdMs = (map['dateCreatedMs'] as num?)?.toInt() ?? 0;
    final modifiedMs = (map['dateModifiedMs'] as num?)?.toInt() ?? 0;
    return MediaInfo(
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      cameraModel: map['cameraModel'] as String?,
      dateTimeOriginal: map['dateTimeOriginal'] as String?,
      dateCreated: DateTime.fromMillisecondsSinceEpoch(createdMs),
      dateModified: DateTime.fromMillisecondsSinceEpoch(modifiedMs),
    );
  }
}

String formatFileSize(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  double size = bytes.toDouble();
  int unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }
  return unitIndex == 0
      ? '${size.round()} ${units[unitIndex]}'
      : '${size.toStringAsFixed(1)} ${units[unitIndex]}';
}
