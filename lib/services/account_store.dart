import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Тіркелген аккаунттар. Құпиясөздің ӨЗІ ешқашан сақталмайды —
/// тек оның тұзды хэші (salt + SHA-256).
///
/// Сақталу түрі (`accounts` кілті, JSON):
/// {
///   "nurs@narxoz.kz": {
///     "name": "Arystanbek Nurseyit",
///     "salt": "x9Kq...==",
///     "hash": "3f7a...c1"      ← sha256(salt + ":" + құпиясөз)
///   }
/// }
///
/// Неге тұз (salt)? Екі адамның құпиясөзі бірдей болса да, хэштері әртүрлі
/// болады, және дайын «хэш кестелерімен» (rainbow tables) табу мүмкін болмайды.
///
/// Қайда сақталады? **Keychain (iOS) / KeyStore (Android)** — flutter_secure_storage.
///   • шифрланған;
///   • iOS-та қолданба өшіріліп, қайта орнатылса да сол iPhone-да сақталады
///     (SharedPreferences қолданбамен бірге өшеді — аккаунт жоғалатын).
/// Бұрынғы нұсқадағы SharedPreferences-тегі аккаунттар бірінші оқылғанда осында көшіріледі.
class AccountStore {
  static const String storageKey = 'accounts_v2';
  static const String legacyPrefsKey = 'accounts';

  AccountStore({FlutterSecureStorage? storage, Future<SharedPreferences> Function()? prefs})
      : _storage = storage ?? const FlutterSecureStorage(),
        _prefs = prefs ?? SharedPreferences.getInstance;

  final FlutterSecureStorage _storage;
  final Future<SharedPreferences> Function() _prefs;

  /// Аккаунт жасау немесе жаңарту (сол email қайта тіркелсе — құпиясөз ауысады).
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final accounts = await _readAll();
    final salt = _newSalt();
    accounts[_normalize(email)] = {
      'name': fullName.trim(),
      'salt': salt,
      'hash': hashPassword(password, salt),
    };
    await _storage.write(key: storageKey, value: jsonEncode(accounts));
  }

  /// Email мен құпиясөз дұрыс болса — аккаунт иесінің аты, әйтпесе null.
  Future<String?> verify(String email, String password) async {
    final account = (await _readAll())[_normalize(email)];
    if (account is! Map) return null;

    final salt = account['salt'] as String? ?? '';
    final savedHash = account['hash'] as String? ?? '';
    if (hashPassword(password, salt) != savedHash) return null;

    final name = account['name'] as String? ?? '';
    return name.isEmpty ? null : name;
  }

  Future<bool> exists(String email) async {
    return (await _readAll()).containsKey(_normalize(email));
  }

  /// sha256(salt + ":" + құпиясөз) → 64 таңбалы hex жол.
  static String hashPassword(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static String _newSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  static String _normalize(String email) => email.trim().toLowerCase();

  /// Барлық аккаунт: алдымен Keychain/KeyStore; ол бос болса — ескі
  /// SharedPreferences-тен бір рет көшіреміз (миграция), сосын ескісін өшіреміз.
  Future<Map<String, dynamic>> _readAll() async {
    final secure = _decode(await _storage.read(key: storageKey));
    if (secure.isNotEmpty) return secure;

    try {
      final prefs = await _prefs();
      final legacy = _decode(prefs.getString(legacyPrefsKey));
      if (legacy.isNotEmpty) {
        await _storage.write(key: storageKey, value: jsonEncode(legacy));
        await prefs.remove(legacyPrefsKey);
      }
      return legacy;
    } catch (_) {
      return secure;
    }
  }

  static Map<String, dynamic> _decode(String? raw) {
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }
}
