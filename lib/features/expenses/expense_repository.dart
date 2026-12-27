import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'expense_model.dart';

class ExpenseRepository {
  ExpenseRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('You must be logged in.');
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _col => _firestore
      .collection('users')
      .doc(_uid)
      .collection('expenses');

  Stream<List<Expense>> watchExpenses() {
    return _col.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((d) => Expense.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  Future<bool> existsWithTitle(String title, {String? excludeId}) async {
    final key = title.trim().toLowerCase();
    final q = await _col.where('titleLower', isEqualTo: key).limit(2).get();
    return q.docs.any((d) => d.id != excludeId);
  }

  Future<void> addExpense(Expense expense) async {
    await _col.add(expense.toMap(forCreate: true));
  }

  Future<void> updateExpense(Expense expense) async {
    await _col.doc(expense.id).update(expense.toMap());
  }

  Future<void> deleteExpense(String id) async {
    await _col.doc(id).delete();
  }

  static String messageFor(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'You do not have permission to do this. Please log in again.';
      }
      if (error.code == 'unavailable' || error.code == 'network-request-failed') {
        return 'No internet connection. Please try again.';
      }
      return error.message ?? 'Could not save expense. Please try again.';
    }
    if (error is StateError) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
