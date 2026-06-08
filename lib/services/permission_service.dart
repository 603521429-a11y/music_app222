import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.status;
      if (status.isGranted) return true;

      final result = await Permission.storage.request();
      return result.isGranted;
    } else if (Platform.isIOS) {
      final status = await Permission.storage.status;
      if (status.isGranted) return true;

      final result = await Permission.storage.request();
      return result.isGranted;
    }

    return true;
  }

  static Future<bool> requestAudioPermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.audio.status;
      if (status.isGranted) return true;

      final result = await Permission.audio.request();
      return result.isGranted;
    }

    return true;
  }

  static Future<bool> requestNotificationPermission() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final status = await Permission.notification.status;
      if (status.isGranted) return true;

      final result = await Permission.notification.request();
      return result.isGranted;
    }

    return true;
  }

  static Future<Map<Permission, PermissionStatus>> requestAllPermissions() async {
    final permissions = <Permission>[];

    if (Platform.isAndroid) {
      permissions.add(Permission.storage);
      permissions.add(Permission.notification);

      try {
        permissions.add(Permission.audio);
      } catch (e) {
        // 低版本 Android 不支持
      }
    } else if (Platform.isIOS) {
      permissions.add(Permission.storage);
      permissions.add(Permission.notification);
    }

    if (permissions.isEmpty) {
      return {};
    }

    final statuses = await permissions.request();

    statuses.forEach((permission, status) {
      debugPrint('$permission: $status');
    });

    return statuses;
  }

  static Future<bool> isPermanentlyDenied(Permission permission) async {
    final status = await permission.status;
    return status.isPermanentlyDenied;
  }

  static Future<void> openAppSettings() async {
    await openAppSettings();
  }
}
