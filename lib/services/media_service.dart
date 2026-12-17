import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

sealed class MediaResult {
  const MediaResult();
}

final class MediaPicked extends MediaResult {
  final String path;
  const MediaPicked(this.path);
}

final class MediaCancelled extends MediaResult {
  const MediaCancelled();
}

final class MediaPermissionDenied extends MediaResult {
  final bool permanently;
  const MediaPermissionDenied({required this.permanently});
}

final class MediaUnavailable extends MediaResult {
  final String message;
  const MediaUnavailable(this.message);
}

class MediaService {
  MediaService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const String folderName = 'diary_photos';

  Future<MediaResult> pick(ImageSource source) async {
    if (source == ImageSource.camera && defaultTargetPlatform == TargetPlatform.android) {
      final status = await ph.Permission.camera.request();
      if (status.isPermanentlyDenied) return const MediaPermissionDenied(permanently: true);
      if (!status.isGranted) return const MediaPermissionDenied(permanently: false);
    }

    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
      return file == null ? const MediaCancelled() : MediaPicked(file.path);
    } on PlatformException catch (e) {
      if (e.code.contains('access_denied')) return const MediaPermissionDenied(permanently: true);
      if (e.code == 'no_available_camera') {
        return const MediaUnavailable('Бұл құрылғыда камера жоқ (симулятор?). Галереяны қолданыңыз.');
      }
      return MediaUnavailable(e.message ?? e.code);
    } catch (e) {
      return MediaUnavailable('$e');
    }
  }

  static Future<String> photosDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, folderName));
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir.path;
  }

  static Future<String> persist(String tempPath, String photosDir, {String prefix = 'diary'}) async {
    final ext = p.extension(tempPath).isEmpty ? '.jpg' : p.extension(tempPath);
    final name = '${prefix}_${DateTime.now().microsecondsSinceEpoch}$ext';
    await File(tempPath).copy(p.join(photosDir, name));
    return name;
  }

  static Future<bool> openAppSettings() => ph.openAppSettings();
}
