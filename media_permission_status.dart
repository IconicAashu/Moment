/// Granular media access states across Android 10 - 15+.
enum MediaPermissionStatus {
  notDetermined,
  granted,
  limited,
  denied,
  permanentlyDenied;

  bool get hasAccess =>
      this == MediaPermissionStatus.granted ||
      this == MediaPermissionStatus.limited;
}
