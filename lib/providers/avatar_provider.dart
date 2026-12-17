import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/media_service.dart';

class AvatarProvider extends ChangeNotifier {
  AvatarProvider({Future<String> Function()? photosDirectory})
      : _photosDirectory = photosDirectory ?? MediaService.photosDirectory;

  static const String prefsKey = 'avatar_file';

  final Future<String> Function() _photosDirectory;
  String? _path;

  String? get path => _path;
  bool get hasAvatar => _path != null;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(prefsKey);
      if (name == null) return;
      final full = p.join(await _photosDirectory(), name);
      if (File(full).existsSync()) {
        _path = full;
        notifyListeners();
      } else {
        await prefs.remove(prefsKey);
      }
    } catch (e) {
      debugPrint('Аватарды оқу мүмкін болмады: $e');
    }
  }

  Future<void> setFromPicked(String tempPath) async {
    final dir = await _photosDirectory();
    final name = await MediaService.persist(tempPath, dir, prefix: 'avatar');
    final old = _path;
    _path = p.join(dir, name);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, name);
    if (old != null) _deleteQuietly(old);
  }

  Future<void> remove() async {
    final old = _path;
    _path = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
    if (old != null) _deleteQuietly(old);
  }

  void _deleteQuietly(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}
