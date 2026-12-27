import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart'
    show Firebase, FirebaseException;
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

import '../../app/app_settings.dart';
import '../../core/services/cloud_store.dart';
import '../../core/services/user_profile_service.dart';
import '../../core/utils/phone_utils.dart';
import '../../core/utils/user_store.dart';

/// Firebase Authentication operations and the only place that decides whether
/// a farmer is signed in. Profiles, farm data and images live in Firebase;
/// only device settings and the PIN remain on the device.
class AuthService {
  AuthService._();

  // Optional fallback for Android Google Sign-In when google-services.json has
  // no web OAuth client (oauth_client client_type 3). Pass the Web client ID
  // via: --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static final ValueNotifier<int> authRevision = ValueNotifier<int>(0);
  static bool _listening = false;
  static Future<void>? _googleInit;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool get isSignedIn =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  static void startAuthListener() {
    if (_listening || Firebase.apps.isEmpty) return;
    _listening = true;
    FirebaseAuth.instance.authStateChanges().listen((_) {
      authRevision.value++;
    });
  }

  static String normalizePhone(String value) =>
      PhoneUtils.normalizePakistanPhone(value);

  static bool isValidEmail(String value) =>
      _emailPattern.hasMatch(value.trim());

  /// Returns null on success, otherwise a farmer-friendly message.
  static Future<String?> register({
    required String fullName,
    required String email,
    required String phone,
    required String farmName,
    required String location,
    required double landAcres,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = normalizePhone(phone);

    if (!isValidEmail(cleanEmail)) {
      return 'Please enter a valid email address';
    }
    if (cleanPhone.length != 10) {
      return 'Enter a valid Pakistan mobile number (10 digits)';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }

    UserCredential? credential;
    try {
      credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final uid = credential.user!.uid;
      final now = DateTime.now().toUtc().toIso8601String();
      await UserProfileService.create(uid, {
        'uid': uid,
        'fullName': fullName.trim(),
        'email': cleanEmail,
        'phone': cleanPhone,
        'farmName': farmName.trim(),
        'location': location.trim(),
        'landAcres': landAcres,
        'createdAt': now,
        'updatedAt': now,
      });

      CloudStore.reset();
      await CloudStore.migrateFromSharedPreferences(uid);
      await _saveProfile({
        'uid': uid,
        'fullName': fullName.trim(),
        'email': cleanEmail,
        'phone': cleanPhone,
        'farmName': farmName.trim(),
        'location': location.trim(),
        'landAcres': landAcres,
        'createdAt': now,
      }, fallbackUid: uid, fallbackEmail: cleanEmail);
      return null;
    } on FirebaseAuthException catch (e) {
      return messageFor(e);
    } on FirebaseException catch (e) {
      await _undoFailedRegistration(credential);
      return '${messageFor(e)} Your profile could not be saved; please try again.';
    } catch (_) {
      await _undoFailedRegistration(credential);
      return 'Your profile could not be saved. Please try again.';
    }
  }

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    if (!isValidEmail(email)) return 'Please enter a valid email address';

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user!;
      final profile = await UserProfileService.read(user.uid);
      if (profile == null) {
        await _clearSession();
        return 'This account has no farmer profile. Please contact support.';
      }
      if (normalizePhone((profile['phone'] as String?) ?? '').length != 10) {
        await _clearSession();
        return 'This account has no valid farmer phone number. Please contact support.';
      }

      CloudStore.reset();
      await CloudStore.migrateFromSharedPreferences(user.uid);
      await _saveProfile(profile,
          fallbackUid: user.uid, fallbackEmail: user.email);
      return null;
    } on FirebaseAuthException catch (e) {
      return messageFor(e);
    } on FirebaseException catch (e) {
      await _clearSession();
      return messageFor(e);
    } catch (_) {
      return 'Sign in failed. Please try again.';
    }
  }

  static Future<String?> signInWithGoogle() async {
    try {
      await _initializeGoogleSignIn();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return 'Google sign-in did not return a valid token. Please try again.';
      }

      final credential = await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      final user = credential.user;
      if (user == null) {
        await _clearSession();
        return 'Google sign-in failed. Please try again.';
      }
      final email =
          (googleUser.email.isNotEmpty ? googleUser.email : user.email ?? '')
              .trim()
              .toLowerCase();
      if (!isValidEmail(email)) {
        await _clearSession();
        return 'This Google account has no valid email address.';
      }

      var profile = await UserProfileService.read(user.uid);
      if (profile == null) {
        final now = DateTime.now().toUtc().toIso8601String();
        final name = googleUser.displayName?.trim();
        profile = {
          'uid': user.uid,
          'fullName':
              (name == null || name.isEmpty) ? email.split('@').first : name,
          'email': email,
          'phone': '',
          'farmName': 'My farm',
          'location': 'Not set',
          'landAcres': 0.0,
          'createdAt': now,
          'updatedAt': now,
        };
        await UserProfileService.create(user.uid, profile);
      }

      CloudStore.reset();
      await CloudStore.migrateFromSharedPreferences(user.uid);
      await _saveProfile(profile, fallbackUid: user.uid, fallbackEmail: email);
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted ||
          e.code == GoogleSignInExceptionCode.uiUnavailable) {
        return null;
      }
      return messageFor(e);
    } on FirebaseAuthException catch (e) {
      await _clearSession();
      return messageFor(e);
    } on FirebaseException catch (e) {
      await _clearSession();
      return messageFor(e);
    } on PlatformException catch (e) {
      await _clearSession();
      return messageFor(e);
    } catch (_) {
      await _clearSession();
      return 'Google sign-in failed. Please try again.';
    }
  }

  /// Returns null when the reset email was requested, otherwise an error.
  static Future<String?> sendPasswordResetEmail(String email) async {
    if (!isValidEmail(email)) return 'Please enter a valid email address';
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.trim().toLowerCase(),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return messageFor(e);
    } on FirebaseException catch (e) {
      return messageFor(e);
    } catch (_) {
      return 'Could not send the reset email. Please try again.';
    }
  }

  /// Signs out of Firebase and removes the local session used by farm stores.
  static Future<void> logout() async {
    AppSettingsController.instance.lock();
    try {
      if (_googleInit != null) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }
    } finally {
      await UserStore.logout();
      authRevision.value++;
    }
  }

  /// Used by the PIN recovery dialog. The current Firebase password is the
  /// only accepted proof.
  static Future<bool> verifyAccountPassword(String password) async {
    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    final email = await _currentEmail();
    if (user != null && email != null) {
      try {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: password),
        );
        return true;
      } on FirebaseAuthException {
        return false;
      }
    }
    return false;
  }

  /// Returns null on success, otherwise a farmer-friendly message.
  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    if (user == null) return 'Please log in again';

    final email = await _currentEmail();
    if (email == null) {
      return 'Your account email is missing. Please log in again.';
    }
    if (newPassword.length < 6) return 'Password must be at least 6 characters';

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      return messageFor(e);
    } on FirebaseException catch (e) {
      return messageFor(e);
    } catch (_) {
      return 'Could not change the password. Please try again.';
    }
  }

  /// Keeps the Firestore profile in sync after profile edits.
  static Future<String?> updateProfile({
    required String fullName,
    required String farmName,
    required String location,
  }) async {
    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    if (user == null) return 'Please log in again';

    try {
      final profile = await UserProfileService.read(user.uid);
      if (profile == null) return 'Your farmer profile was not found.';
      await UserProfileService.update(user.uid, {
        ...profile,
        'fullName': fullName,
        'farmName': farmName,
        'location': location,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      });
      return null;
    } on FirebaseException catch (e) {
      return messageFor(e);
    } catch (_) {
      return 'Could not save your profile. Please try again.';
    }
  }

  static Future<void> _initializeGoogleSignIn() async {
    final pending = _googleInit;
    if (pending != null) return pending;
    final future = GoogleSignIn.instance.initialize(
      serverClientId:
          _googleServerClientId.isEmpty ? null : _googleServerClientId,
    );
    _googleInit = future;
    try {
      await future;
    } catch (_) {
      _googleInit = null;
      rethrow;
    }
  }

  static Future<String?> _currentEmail() async {
    final profile = await UserStore.getCurrentUser();
    final email = profile?['email'];
    if (email is String && email.isNotEmpty) return email;
    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    return user?.email;
  }

  static Future<void> _saveProfile(
    Map<String, dynamic> profile, {
    required String fallbackUid,
    String? fallbackEmail,
  }) async {
    final uid = (profile['uid'] as String?) ?? fallbackUid;
    final email = (profile['email'] as String?) ?? fallbackEmail ?? '';
    final contactPhone = normalizePhone((profile['phone'] as String?) ?? '');
    await UserStore.saveFirebaseProfile(
      phone: contactPhone,
      contactPhone: contactPhone,
      uid: uid,
      email: email,
      fullName: (profile['fullName'] as String?) ?? '',
      farmName: (profile['farmName'] as String?) ?? '',
      location: (profile['location'] as String?) ?? '',
      landAcres: (profile['landAcres'] as num?)?.toDouble() ?? 0,
      createdAt: (profile['createdAt'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      removeLegacyCredentials: false,
    );
  }

  static Future<void> _undoFailedRegistration(
      UserCredential? credential) async {
    if (credential?.user != null) {
      try {
        await credential!.user!.delete();
      } catch (_) {}
    }
    await _clearSession();
  }

  static Future<void> _clearSession() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {}
    await UserStore.logout();
  }

  /// Converts Firebase codes into short messages farmers can act on.
  static String messageFor(Object error) {
    if (error is GoogleSignInException) {
      final details = [
        error.code.name,
        if (error.description != null && error.description!.isNotEmpty)
          error.description!,
      ].join(': ');
      switch (error.code) {
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return 'Google sign-in is not configured for this app yet (missing Firebase web OAuth client / SHA-1). $details';
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
        case GoogleSignInExceptionCode.uiUnavailable:
          // On Android this can also indicate a config/SHA mismatch.
          return 'Google sign-in was cancelled or could not start. If this keeps happening, check Google provider, SHA-1, and google-services.json. $details';
        default:
          return 'Google sign-in failed. Please try again. $details';
      }
    }
    if (error is PlatformException) {
      final text = [error.code, error.message]
          .whereType<String>()
          .join(' ')
          .toLowerCase();
      if (text.contains('network')) {
        return 'No internet connection. Please try again.';
      }
      return 'Google sign-in failed on this device. Please check Google Play services and try again.';
    }
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email is already registered. Please log in.';
        case 'account-exists-with-different-credential':
          return 'This email already has an account with another sign-in method. Please use that method.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'user-not-found':
          return 'No account was found for this email.';
        case 'user-disabled':
          return 'This account has been disabled. Please contact support.';
        case 'network-request-failed':
          return 'No internet connection. Please try again.';
        case 'expired-action-code':
          return 'The reset link has expired. Please request a new one.';
        case 'invalid-action-code':
          return 'This reset link is invalid or has already been used.';
        case 'invalid-recipient-email':
          return 'That email address cannot receive reset messages. Check it and try again.';
        case 'invalid-sender':
        case 'invalid-message-payload':
          return 'The password reset email is not configured correctly. Please contact support.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a few minutes.';
        case 'operation-not-allowed':
          return 'Email/password sign-in is not enabled yet.';
        default:
          return 'Sign in failed. Please try again.';
      }
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to access this profile.';
        case 'unavailable':
        case 'network-request-failed':
          return 'Firebase is unavailable. Check your connection and try again.';
        default:
          return 'Firebase could not complete the request. Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
