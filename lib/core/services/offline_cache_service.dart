import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// خدمة التخزين المحلي المؤقت لجميع شاشات البوابة للعمل الكامل بدون إنترنت (Offline-First).
class OfflineCacheService {
  OfflineCacheService._();
  static final OfflineCacheService instance = OfflineCacheService._();

  static const String _prefix = 'offline_cache_v1_';

  Future<void> saveJson(String key, dynamic data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefix$key', jsonEncode(data));
      await prefs.setString(
        AppConstants.keyLastSyncAt,
        DateTime.now().toIso8601String(),
      );
    } catch (_) {}
  }

  Future<dynamic> readJson(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$key');
      if (raw == null || raw.isEmpty) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> readMap(String key) async {
    final decoded = await readJson(key);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return null;
  }

  Future<List<Map<String, dynamic>>?> readList(String key) async {
    final decoded = await readJson(key);
    if (decoded is List) {
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return null;
  }

  Future<DateTime?> getLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.keyLastSyncAt);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }
}
