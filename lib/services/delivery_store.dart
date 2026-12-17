import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/delivery_info.dart';

class DeliveryStore {
  static const String _key = 'last_delivery';

  DeliveryStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<void> save(DeliveryInfo info) {
    final map = info.toMap()..remove('comment');
    return _storage.write(key: _key, value: jsonEncode(map));
  }

  Future<DeliveryInfo?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      return DeliveryInfo.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() => _storage.delete(key: _key);
}
