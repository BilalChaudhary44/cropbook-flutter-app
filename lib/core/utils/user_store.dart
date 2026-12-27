import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;

import '../services/cloud_image_store.dart';
import '../services/cloud_store.dart';
import '../services/user_profile_service.dart';

import 'phone_utils.dart';
import 'secure_hash.dart';

/// Legacy/test-only local account helpers plus the Firebase-backed profile
/// access used by the app after sign-in.
class UserStore {
  static bool get _isCloud =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  static Future<bool> registerUser({
    required String fullName,
    required String phone,
    required String farmName,
    required String location,
    required double landAcres,
    required String password,
  }) async {
    if (_isCloud) return false;
    final prefs = await CloudStore.getInstance();

    if (prefs.containsKey('user_$phone')) {
      return false;
    }

    final salt = SecureHash.newSalt();
    final userData = {
      'fullName': fullName,
      'phone': phone,
      'farmName': farmName,
      'location': location,
      'landAcres': landAcres,
      'passwordSalt': salt,
      'passwordHash': SecureHash.hash(password, salt),
      'createdAt': DateTime.now().toIso8601String(),
    };

    await prefs.setString('user_$phone', jsonEncode(userData));
    return true;
  }

  static Future<String?> login({
    required String phone,
    required String password,
  }) async {
    if (_isCloud) return 'Use email and password to sign in';
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('user_$phone');
    if (raw == null) return 'No account found with this phone number';

    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return 'Account data is corrupted. Please sign up again.';
    }

    if (!_verifyPassword(data, password)) {
      return 'Incorrect password';
    }
    if (data['password'] is String) {
      final salt = SecureHash.newSalt();
      data['passwordSalt'] = salt;
      data['passwordHash'] = SecureHash.hash(password, salt);
      data.remove('password');
      await prefs.setString('user_$phone', jsonEncode(data));
    }

    await prefs.setString('logged_in_phone', phone);
    return null;
  }

  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_isCloud) return 'Change your password in Firebase Auth';
    final phone = await getLoggedInPhone();
    if (phone == null) return 'You are not logged in';

    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('user_$phone');
    if (raw == null) return 'Account not found';

    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return 'Account data is corrupted. Please sign up again.';
    }

    if (!_verifyPassword(data, currentPassword)) {
      return 'Current password is incorrect';
    }

    final salt = SecureHash.newSalt();
    data['passwordSalt'] = salt;
    data['passwordHash'] = SecureHash.hash(newPassword, salt);
    data.remove('password');
    await prefs.setString('user_$phone', jsonEncode(data));
    return null;
  }

  static Future<bool> verifyCurrentPassword(String password) async {
    if (_isCloud) return false;
    final phone = await getLoggedInPhone();
    if (phone == null) return false;

    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('user_$phone');
    if (raw == null) return false;

    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return false;
    }

    return _verifyPassword(data, password);
  }

  static Future<String?> getLoggedInPhone() async {
    if (_isCloud) {
      final profile =
          await UserProfileService.read(FirebaseAuth.instance.currentUser!.uid);
      return profile?['phone'] as String?;
    }
    final prefs = await CloudStore.getInstance();
    return prefs.getString('logged_in_phone');
  }

  static Future<Map<String, dynamic>?> getCurrentUser() async {
    if (_isCloud) {
      return UserProfileService.read(FirebaseAuth.instance.currentUser!.uid);
    }
    final phone = await getLoggedInPhone();
    if (phone == null) return null;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('user_$phone');
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> logout() async {
    CloudStore.reset();
    if (_isCloud) return;
    final prefs = await CloudStore.getInstance();
    await prefs.remove('logged_in_phone');
  }

  static Future<void> updateCurrentUser(Map<String, dynamic> updates) async {
    if (_isCloud) {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final profile = await UserProfileService.read(uid);
      if (profile == null) return;
      await UserProfileService.update(uid, {...profile, ...updates});
      return;
    }
    final phone = await getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('user_$phone');
    if (raw == null) return;

    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    data.addAll(updates);
    await prefs.setString('user_$phone', jsonEncode(data));
  }

  static Future<bool> hasLocalAccount(String phone) async {
    if (_isCloud) return false;
    final prefs = await CloudStore.getInstance();
    return prefs.containsKey('user_$phone');
  }

  static Future<String?> findLocalPhone(String phone) async {
    if (_isCloud) return null;
    final prefs = await CloudStore.getInstance();
    final normalized = PhoneUtils.normalizePakistanPhone(phone);
    for (final key in prefs.getKeys()) {
      if (!key.startsWith('user_')) continue;
      final candidate = key.substring(5);
      if (PhoneUtils.normalizePakistanPhone(candidate) == normalized) {
        return candidate;
      }
    }
    return null;
  }

  static Future<String?> getLocalPhoneForUid(String uid) async {
    if (_isCloud) return null;
    final prefs = await CloudStore.getInstance();
    return prefs.getString('firebase_local_phone_$uid');
  }

  static Future<bool> verifyPasswordForPhone(
    String phone,
    String password,
  ) async {
    if (_isCloud) return false;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('user_$phone');
    if (raw == null) return false;
    try {
      return _verifyPassword(jsonDecode(raw) as Map<String, dynamic>, password);
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveFirebaseProfile({
    required String phone,
    String? contactPhone,
    required String uid,
    required String email,
    required String fullName,
    required String farmName,
    required String location,
    required double landAcres,
    required String createdAt,
    required bool removeLegacyCredentials,
  }) async {
    if (_isCloud) {
      final profile = await UserProfileService.read(uid) ?? <String, dynamic>{};
      await UserProfileService.update(uid, {
        ...profile,
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phone': contactPhone ?? phone,
        'farmName': farmName,
        'location': location,
        'landAcres': landAcres,
        'createdAt': profile['createdAt'] ?? createdAt,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      });
      return;
    }

    final prefs = await CloudStore.getInstance();
    final key = 'user_$phone';
    Map<String, dynamic> data = {};
    final raw = prefs.getString(key);
    if (raw != null) {
      try {
        data = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        data = {};
      }
    }
    data.addAll({
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'phone': contactPhone ?? phone,
      'farmName': farmName,
      'location': location,
      'landAcres': landAcres,
      'createdAt': createdAt,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (removeLegacyCredentials) {
      data.remove('password');
      data.remove('passwordHash');
      data.remove('passwordSalt');
    }
    await prefs.setString(key, jsonEncode(data));
    await prefs.setString('logged_in_phone', phone);
    await prefs.setString('firebase_local_phone_$uid', phone);
  }

  static bool _verifyPassword(Map<String, dynamic> data, String password) {
    final storedHash = data['passwordHash'] as String?;
    final storedSalt = data['passwordSalt'] as String?;
    if (storedHash != null && storedSalt != null) {
      return SecureHash.verify(password, storedHash, storedSalt);
    }
    final legacy = data['password'];
    return legacy is String && legacy == password;
  }
}

class ProfileImageStore {
  static Future<String?> loadPath(String phone) async {
    if (_cloudProfileImage) {
      final profile =
          await UserProfileService.read(FirebaseAuth.instance.currentUser!.uid);
      final url = profile?['photoUrl'] as String?;
      return (url == null || url.isEmpty) ? null : url;
    }
    final prefs = await CloudStore.getInstance();
    final path = prefs.getString('profile_image_$phone');
    if (path == null) return null;
    if (!File(path).existsSync()) return null;
    return path;
  }

  static Future<void> savePath(String phone, String path) async {
    if (_cloudProfileImage) {
      await UserStore.updateCurrentUser({'photoUrl': path});
      return;
    }
    final prefs = await CloudStore.getInstance();
    await prefs.setString('profile_image_$phone', path);
  }

  static Future<void> removePath(String phone) async {
    if (_cloudProfileImage) {
      await CloudImageStore.delete(await loadPath(phone));
      await UserStore.updateCurrentUser({'photoUrl': ''});
      return;
    }
    final prefs = await CloudStore.getInstance();
    await prefs.remove('profile_image_$phone');
  }

  static bool get _cloudProfileImage =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;
}
