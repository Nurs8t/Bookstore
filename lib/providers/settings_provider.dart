import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppTextSize {
  small('Кіші', 0.9),
  normal('Қалыпты', 1.0),
  large('Үлкен', 1.15),
  extraLarge('Өте үлкен', 1.3);

  const AppTextSize(this.label, this.factor);

  final String label;
  final double factor;
}

class SettingsProvider extends ChangeNotifier {
  static const String darkModeKey = 'app_theme_dark_mode';
  static const String displayNameKey = 'user_display_name';
  static const String textSizeKey = 'app_text_size';
  static const String biometricLockKey = 'biometric_lock';
  static const String defaultName = 'Guest User';

  SettingsProvider([this._prefs])
      : _isDarkMode = _prefs?.getBool(darkModeKey) ?? false,
        _displayName = _prefs?.getString(displayNameKey) ?? defaultName,
        _textSize = AppTextSize.values.asNameMap()[_prefs?.getString(textSizeKey)] ??
            AppTextSize.normal,
        _biometricLock = _prefs?.getBool(biometricLockKey) ?? false;

  final SharedPreferences? _prefs;

  bool _isDarkMode;
  String _displayName;
  AppTextSize _textSize;
  bool _biometricLock;

  bool get isDarkMode => _isDarkMode;
  String get displayName => _displayName;
  AppTextSize get textSize => _textSize;

  bool get biometricLock => _biometricLock;

  Future<void> setBiometricLock(bool value) async {
    if (value == _biometricLock) return;
    _biometricLock = value;
    notifyListeners();
    await _prefs?.setBool(biometricLockKey, value);
  }

  Future<void> setTextSize(AppTextSize value) async {
    if (value == _textSize) return;
    _textSize = value;
    notifyListeners();
    await _prefs?.setString(textSizeKey, value.name);
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    await _prefs?.setBool(darkModeKey, value);
  }

  Future<void> setDisplayName(String name) async {
    final trimmed = name.trim();
    _displayName = trimmed.isEmpty ? defaultName : trimmed;
    notifyListeners();
    if (trimmed.isEmpty) {
      await _prefs?.remove(displayNameKey);
    } else {
      await _prefs?.setString(displayNameKey, trimmed);
    }
  }
}
