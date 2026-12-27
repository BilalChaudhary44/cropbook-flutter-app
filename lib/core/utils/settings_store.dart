import 'package:shared_preferences/shared_preferences.dart';

import 'secure_hash.dart';

/// Persists app-wide settings (language, theme, currency, area unit, PIN lock).
///
/// These settings are global (not per user) and are kept in SharedPreferences
/// so they survive app restarts and work fully offline.
class SettingsStore {
  static const _kLanguage = 'settings_language';
  static const _kThemeMode = 'settings_theme_mode';
  static const _kCurrency = 'settings_currency';
  static const _kAreaUnit = 'settings_area_unit';
  static const _kPinEnabled = 'settings_pin_enabled';
  static const _kPinHash = 'settings_pin_hash';
  static const _kPinSalt = 'settings_pin_salt';
  // Old key from before the PIN was hashed. Kept only so existing PINs can be
  // upgraded instead of locking the farmer out.
  static const _kLegacyPinCode = 'settings_pin_code';

  // ----- Language ('en' | 'ur') -----
  static Future<String> language() async =>
      (await SharedPreferences.getInstance()).getString(_kLanguage) ?? 'en';

  static Future<void> setLanguage(String code) async =>
      (await SharedPreferences.getInstance()).setString(_kLanguage, code);

  // ----- Theme mode ('system' | 'light' | 'dark') -----
  static Future<String> themeMode() async =>
      (await SharedPreferences.getInstance()).getString(_kThemeMode) ?? 'system';

  static Future<void> setThemeMode(String mode) async =>
      (await SharedPreferences.getInstance()).setString(_kThemeMode, mode);

  // ----- Currency code (Pakistan Rupee by default) -----
  static Future<String> currency() async =>
      (await SharedPreferences.getInstance()).getString(_kCurrency) ?? 'PKR';

  static Future<void> setCurrency(String code) async =>
      (await SharedPreferences.getInstance()).setString(_kCurrency, code);

  // ----- Default area unit ('Acre' | 'Kanal' | 'Marla' | 'Hectare') -----
  static Future<String> areaUnit() async =>
      (await SharedPreferences.getInstance()).getString(_kAreaUnit) ?? 'Acre';

  static Future<void> setAreaUnit(String unit) async =>
      (await SharedPreferences.getInstance()).setString(_kAreaUnit, unit);

  // ----- Optional PIN app lock -----
  static Future<bool> pinEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_kPinEnabled) ?? false;

  /// Upgrades a PIN saved before hashing existed (plain `settings_pin_code`)
  /// into a salt + hash, so the farmer's existing PIN keeps working. Safe to
  /// call repeatedly; does nothing once there is no legacy PIN left.
  static Future<void> migrateLegacyPin() async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(_kLegacyPinCode);
    if (legacy == null || legacy.isEmpty) return;
    final salt = SecureHash.newSalt();
    await prefs.setString(_kPinHash, SecureHash.hash(legacy, salt));
    await prefs.setString(_kPinSalt, salt);
    await prefs.setBool(_kPinEnabled, true);
    await prefs.remove(_kLegacyPinCode);
  }

  static Future<String?> pinHash() async =>
      (await SharedPreferences.getInstance()).getString(_kPinHash);

  static Future<String?> pinSalt() async =>
      (await SharedPreferences.getInstance()).getString(_kPinSalt);

  /// Checks an entered PIN against the stored hash.
  static Future<bool> verifyPin(String code) async {
    final prefs = await SharedPreferences.getInstance();
    final hash = prefs.getString(_kPinHash);
    final salt = prefs.getString(_kPinSalt);
    if (hash == null || salt == null) return false;
    return SecureHash.verify(code, hash, salt);
  }

  /// Saves a new PIN and switches the lock on. Pass null to turn it off.
  static Future<void> setPin(String? code) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == null || code.isEmpty) {
      await prefs.remove(_kPinHash);
      await prefs.remove(_kPinSalt);
      await prefs.setBool(_kPinEnabled, false);
    } else {
      final salt = SecureHash.newSalt();
      await prefs.setString(_kPinHash, SecureHash.hash(code, salt));
      await prefs.setString(_kPinSalt, salt);
      await prefs.setBool(_kPinEnabled, true);
    }
  }
}
