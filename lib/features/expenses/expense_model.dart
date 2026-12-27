import 'package:cloud_firestore/cloud_firestore.dart';

class Expense {
  final String id;
  final String title;
  final double amount;
  final String category;
  final String fieldName;
  final String date;
  final String paidBy;
  final String note;
  final bool isPaid;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.fieldName,
    required this.date,
    required this.paidBy,
    required this.note,
    required this.isPaid,
    this.createdAt,
    this.updatedAt,
  });

  String get titleLower => title.trim().toLowerCase();

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  factory Expense.fromMap(Map<String, dynamic> map, {String? id}) {
    return Expense(
      id: id ?? (map['id'] ?? '').toString(),
      title: (map['title'] ?? map['note'] ?? '').toString(),
      amount: _toDouble(map['amount']),
      category: (map['category'] ?? 'Other').toString(),
      fieldName: (map['fieldName'] ?? 'Unassigned').toString(),
      date: (map['date'] ?? '').toString(),
      paidBy: (map['paidBy'] ?? 'Cash').toString(),
      note: (map['note'] ?? '').toString(),
      isPaid: map['isPaid'] == true || (map['paidBy'] ?? 'Cash') != 'Credit',
      createdAt: _toDate(map['createdAt']),
      updatedAt: _toDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool forCreate = false}) {
    return {
      'title': title.trim(),
      'titleLower': titleLower,
      'amount': amount,
      'category': category,
      'fieldName': fieldName,
      'date': date,
      'paidBy': paidBy,
      'note': note.trim(),
      'isPaid': isPaid,
      'updatedAt': FieldValue.serverTimestamp(),
      if (forCreate) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toLegacyMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category,
      'fieldName': fieldName,
      'date': date,
      'paidBy': paidBy,
      'note': note,
      'isPaid': isPaid,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
    };
  }
}
