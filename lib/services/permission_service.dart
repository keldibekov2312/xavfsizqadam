import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Ilovani birinchi marta ochganda barcha kerakli ruxsatlarni so'raydi.
  /// Foydalanuvchi rad etsa — muammo yo'q, keyinchalik qayta so'raladi.
  static Future<void> requestAll() async {
    final permissions = [
      Permission.camera,
      Permission.microphone,
      Permission.notification,
      Permission.photos,
    ];

    await permissions.request();
  }

  static Future<bool> hasCameraPermission() async =>
      await Permission.camera.isGranted;

  static Future<bool> hasMicrophonePermission() async =>
      await Permission.microphone.isGranted;

  static Future<bool> hasNotificationPermission() async =>
      await Permission.notification.isGranted;

  static Future<bool> hasPhotosPermission() async =>
      await Permission.photos.isGranted;

  /// Sozlamalarga yo'naltiradi (foydalanuvchi "qayta ko'rsatma" tanlagan holat).
  static Future<void> openSettings() => openAppSettings();
}
