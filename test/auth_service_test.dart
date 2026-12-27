import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/user_store.dart';
import 'package:cropbook/features/auth/auth_service.dart';

void main() {
  test('normalizes Pakistan phone numbers for both login identifiers', () {
    expect(AuthService.normalizePhone('+92 300 1234567'), '3001234567');
    expect(AuthService.normalizePhone('0300-1234567'), '3001234567');
    expect(AuthService.normalizePhone('3001234567'), '3001234567');
  });

  test('validates email addresses before calling Firebase', () {
    expect(AuthService.isValidEmail('farmer@example.com'), isTrue);
    expect(AuthService.isValidEmail('farmer@example'), isFalse);
    expect(AuthService.isValidEmail(''), isFalse);
  });

  test('rejects an invalid reset email without calling Firebase', () async {
    expect(
      await AuthService.sendPasswordResetEmail('farmer@example'),
      contains('valid email'),
    );
  });

  test('maps common Firebase errors to readable messages', () {
    expect(
      AuthService.messageFor(
        FirebaseAuthException(code: 'email-already-in-use'),
      ),
      contains('already registered'),
    );
    expect(
      AuthService.messageFor(
        FirebaseAuthException(code: 'invalid-credential'),
      ),
      contains('Incorrect'),
    );
    expect(
      AuthService.messageFor(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        ),
      ),
      contains('permission'),
    );
    expect(
      AuthService.messageFor(
        FirebaseAuthException(code: 'expired-action-code'),
      ),
      contains('expired'),
    );
    expect(
      AuthService.messageFor(
        FirebaseAuthException(code: 'invalid-action-code'),
      ),
      contains('invalid'),
    );
    expect(
      AuthService.messageFor(
        FirebaseAuthException(code: 'network-request-failed'),
      ),
      contains('internet'),
    );
    expect(
      AuthService.messageFor(
        FirebaseAuthException(code: 'invalid-recipient-email'),
      ),
      contains('cannot receive'),
    );
  });

  test('maps Google and linked-account sign-in errors to readable messages',
      () {
    expect(
      AuthService.messageFor(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
        ),
      ),
      contains('not configured'),
    );
    expect(
      AuthService.messageFor(
        FirebaseAuthException(
          code: 'account-exists-with-different-credential',
        ),
      ),
      contains('another sign-in method'),
    );
  });

  test('finds a legacy account saved with a different phone format', () async {
    SharedPreferences.setMockInitialValues({
      'user_+92 300-1234567': jsonEncode({'fullName': 'Old Farmer'}),
    });

    expect(
      await UserStore.findLocalPhone('3001234567'),
      '+92 300-1234567',
    );
  });

  test('Firebase profile mirror never writes a password', () async {
    SharedPreferences.setMockInitialValues({
      'user_3001234567': '{"password":"oldpass1","farmName":"Old Farm"}',
    });

    await UserStore.saveFirebaseProfile(
      phone: '3001234567',
      uid: 'uid-1',
      email: 'farmer@example.com',
      fullName: 'Farmer',
      farmName: 'Green Farm',
      location: 'Sahiwal',
      landAcres: 12,
      createdAt: '2026-01-01T00:00:00.000Z',
      removeLegacyCredentials: true,
    );

    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('user_3001234567')!;
    expect(stored.contains('oldpass1'), isFalse);
    expect(stored.contains('passwordHash'), isFalse);
    expect(stored.contains('Green Farm'), isTrue);
    expect(prefs.getString('logged_in_phone'), '3001234567');
    expect(await UserStore.getLocalPhoneForUid('uid-1'), '3001234567');
  });
}
