import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/media_permission_status.dart';

/// Contract for Android 10-15+ media permission checks and requests.
abstract interface class MediaPermissionService {
  Future<MediaPermissionStatus> checkPermission();
  Future<MediaPermissionStatus> requestPermission();
  Future<bool> openAppSettings();
}

class AndroidMediaPermissionService implements MediaPermissionService {
  static const MethodChannel _channel =
      MethodChannel('com.moment.moment/permissions');

  @override
  Future<MediaPermissionStatus> checkPermission() async {
    try {
      final statusIndex =
          await _channel.invokeMethod<int>('checkMediaPermission');
      return _parseStatus(statusIndex);
    } on PlatformException {
      return MediaPermissionStatus.notDetermined;
    } on MissingPluginException {
      return MediaPermissionStatus.notDetermined;
    }
  }

  @override
  Future<MediaPermissionStatus> requestPermission() async {
    try {
      final statusIndex =
          await _channel.invokeMethod<int>('requestMediaPermission');
      return _parseStatus(statusIndex);
    } on PlatformException {
      return MediaPermissionStatus.denied;
    } on MissingPluginException {
      return MediaPermissionStatus.denied;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      final result = await _channel.invokeMethod<bool>('openAppSettings');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  MediaPermissionStatus _parseStatus(int? index) {
    if (index == null ||
        index < 0 ||
        index >= MediaPermissionStatus.values.length) {
      return MediaPermissionStatus.notDetermined;
    }
    return MediaPermissionStatus.values[index];
  }
}

final mediaPermissionServiceProvider = Provider<MediaPermissionService>((ref) {
  return AndroidMediaPermissionService();
});
