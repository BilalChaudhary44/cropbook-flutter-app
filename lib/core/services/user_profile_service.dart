import 'package:cloud_firestore/cloud_firestore.dart';

/// Stores farmer profiles at `users/{firebaseAuthUid}`.
///
/// Only the signed-in user's own document is accessible; the rules in
/// `firestore.rules` enforce that on the server.
class UserProfileService {
  static const collectionName = 'users';

  static DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection(collectionName).doc(uid);

  static Future<Map<String, dynamic>?> read(String uid) async {
    try {
      final snapshot = await _doc(uid).get();
      return snapshot.data();
    } on FirebaseException {
      rethrow;
    }
  }

  static Future<void> create(String uid, Map<String, dynamic> profile) async {
    try {
      await _doc(uid).set(profile);
    } on FirebaseException {
      rethrow;
    }
  }

  static Future<void> update(String uid, Map<String, dynamic> profile) async {
    try {
      await _doc(uid).set(profile);
    } on FirebaseException {
      rethrow;
    }
  }
}
