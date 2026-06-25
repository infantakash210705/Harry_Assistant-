// lib/core/storage/local_storage.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../errors/exceptions.dart';

/// Lightweight key-value storage for non-sensitive app state: UI
/// preferences, feature flags, cached small settings, "has seen
/// onboarding" style booleans, etc.
///
/// For anything sensitive (auth tokens) use [SecureStorageService] instead.
/// For structured, queryable offline data (messages, tasks, sync queue)
/// use [OfflineCache] (SQLite) instead.
class LocalStorage {
  SharedPreferences? _prefs;

  /// Must be called once during app bootstrap before first use
  /// (typically from initDependencies()).
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _instance {
    final p = _prefs;
    if (p == null) {
      throw const CacheException(
        'LocalStorage.init() must be called before use',
      );
    }
    return p;
  }

  // ── Primitives ──────────────────────────────────────────────────────────
  Future<bool> setString(String key, String value) =>
      _instance.setString(key, value);
  String? getString(String key) => _instance.getString(key);

  Future<bool> setBool(String key, bool value) =>
      _instance.setBool(key, value);
  bool? getBool(String key) => _instance.getBool(key);

  Future<bool> setInt(String key, int value) => _instance.setInt(key, value);
  int? getInt(String key) => _instance.getInt(key);

  Future<bool> setDouble(String key, double value) =>
      _instance.setDouble(key, value);
  double? getDouble(String key) => _instance.getDouble(key);

  Future<bool> setStringList(String key, List<String> value) =>
      _instance.setStringList(key, value);
  List<String>? getStringList(String key) => _instance.getStringList(key);

  // ── JSON objects ────────────────────────────────────────────────────────
  Future<bool> setJson(String key, Map<String, dynamic> value) =>
      _instance.setString(key, jsonEncode(value));

  Map<String, dynamic>? getJson(String key) {
    final raw = _instance.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // ── Removal ─────────────────────────────────────────────────────────────
  Future<bool> remove(String key) => _instance.remove(key);
  Future<bool> clear() => _instance.clear();
  bool containsKey(String key) => _instance.containsKey(key);

  // ── Known keys (single source of truth for storage keys used app-wide) ──
  static const keyHasSeenOnboarding = 'has_seen_onboarding';
  static const keyThemeMode = 'theme_mode';
  static const keyHarryPersona = 'harry_persona';
  static const keyLastSyncTimestamp = 'last_sync_timestamp';
  static const keyNotificationsEnabled = 'notifications_enabled';
  static const keyWaterReminderEnabled = 'water_reminder_enabled';
  static const keyPreferredUnits = 'preferred_units'; // metric | imperial
  static const keyCachedUserProfile = 'cached_user_profile';
  static const keyDeviceId = 'device_id';

  // ── Convenience helpers for common app-wide flags ──────────────────────
  bool get hasSeenOnboarding => getBool(keyHasSeenOnboarding) ?? false;
  Future<void> setHasSeenOnboarding(bool value) =>
      setBool(keyHasSeenOnboarding, value);

  String get harryPersona => getString(keyHarryPersona) ?? 'professional';
  Future<void> setHarryPersona(String value) =>
      setString(keyHarryPersona, value);

  bool get notificationsEnabled =>
      getBool(keyNotificationsEnabled) ?? true;
  Future<void> setNotificationsEnabled(bool value) =>
      setBool(keyNotificationsEnabled, value);
}