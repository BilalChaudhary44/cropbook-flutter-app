import 'package:flutter/material.dart';
import '../core/utils/secure_hash.dart';
import '../core/utils/settings_store.dart';

/// Holds the app-wide settings in memory and tells the app to rebuild when
/// they change. This is a very small, dependency-free stand-in for a full
/// state-management package, so we can keep the project's existing style.
///
/// [CropBookApp] listens to this controller to switch language, theme and
/// text direction instantly.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();

  /// Single shared instance used across the whole app.
  static final AppSettingsController instance = AppSettingsController._();

  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.system;
  String _currency = 'PKR';
  String _areaUnit = 'Acre';
  bool _pinEnabled = false;
  String? _pinHash;
  String? _pinSalt;
  bool _unlocked = false;
  bool _initialized = false;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  String get currency => _currency;
  String get areaUnit => _areaUnit;
  bool get pinEnabled => _pinEnabled;
  bool get unlocked => _unlocked;

  /// Loads saved settings from disk. Called once at app start.
  Future<void> load() async {
    final language = await SettingsStore.language();
    final theme = await SettingsStore.themeMode();
    _locale = Locale(language);
    _themeMode = _themeFromString(theme);
    _currency = await SettingsStore.currency();
    _areaUnit = await SettingsStore.areaUnit();
    await SettingsStore.migrateLegacyPin();
    _pinEnabled = await SettingsStore.pinEnabled();
    _pinHash = await SettingsStore.pinHash();
    _pinSalt = await SettingsStore.pinSalt();
    // Only decide the locked state on the very first load, so re-loading
    // settings inside the app never locks the farmer out mid-session.
    if (!_initialized) {
      _unlocked = !_pinEnabled; // a locked app stays locked until unlocked
      _initialized = true;
    }
    notifyListeners();
  }

  static ThemeMode _themeFromString(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _themeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Future<void> setLanguage(String code) async {
    _locale = Locale(code);
    await SettingsStore.setLanguage(code);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await SettingsStore.setThemeMode(_themeToString(mode));
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    _currency = code;
    await SettingsStore.setCurrency(code);
    notifyListeners();
  }

  Future<void> setAreaUnit(String unit) async {
    _areaUnit = unit;
    await SettingsStore.setAreaUnit(unit);
    notifyListeners();
  }

  /// Turns the PIN lock on (code != null) or off (code == null).
  Future<void> setPin(String? code) async {
    await SettingsStore.setPin(code);
    _pinEnabled = code != null && code.isNotEmpty;
    _pinHash = await SettingsStore.pinHash();
    _pinSalt = await SettingsStore.pinSalt();
    _unlocked = true;
    notifyListeners();
  }

  bool verifyPin(String code) {
    if (_pinHash == null || _pinSalt == null) return false;
    return SecureHash.verify(code, _pinHash!, _pinSalt!);
  }

  void unlock() {
    _unlocked = true;
    notifyListeners();
  }

  void lock() {
    if (_pinEnabled) {
      _unlocked = false;
      notifyListeners();
    }
  }
}
