import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:path_provider/path_provider.dart';

import '../services/cloud_store.dart';
import '../services/user_profile_service.dart';
import '../utils/expense_store.dart';
import '../utils/user_store.dart';

class LocalDatabase {
  static const int schemaVersion = 2;

  static Future<void> migrate() async {}

  static Future<Map<String, dynamic>> exportAll() =>
      CloudStore.getInstance().then((store) => store.exportAll());

  static Future<void> importAll(
    Map<String, dynamic> data, {
    bool clearExisting = false,
  }) async {
    final store = await CloudStore.getInstance();
    await store.importAll(data, clearExisting: clearExisting);
  }

  static Future<Map<String, dynamic>> buildBackupPayload() async {
    final store = await CloudStore.getInstance();
    final data = await store.exportAll();
    final profile = await _safeReadProfile();
    final expenses = await _safeReadExpenses();
    return {
      'version': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'scope': 'cropbook',
      'data': data,
      if (profile != null) 'profile': profile,
      'expenses': expenses,
    };
  }

  static Future<Map<String, dynamic>?> _safeReadProfile() async {
    try {
      final profile = await UserStore.getCurrentUser();
      if (profile == null) return null;
      return Map<String, dynamic>.from(profile);
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> _safeReadExpenses() async {
    try {
      final expenses = await ExpenseStore.loadExpenses();
      return expenses.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  static Future<String> backupToFile({String prefix = 'cropbook_backup'}) async {
    final payload = await buildBackupPayload();
    final dir = await getApplicationDocumentsDirectory();
    final backups = Directory('${dir.path}${Platform.pathSeparator}backups');
    if (!await backups.exists()) {
      await backups.create(recursive: true);
    }

    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File('${backups.path}${Platform.pathSeparator}'
        '${prefix}_$stamp.json');

    await file.writeAsString(jsonEncode(payload));
    return file.path;
  }

  static Future<List<File>> listBackups() async {
    final dir = await getApplicationDocumentsDirectory();
    final backups = Directory('${dir.path}${Platform.pathSeparator}backups');
    if (!await backups.exists()) return [];
    final files = backups
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  static Future<String> restoreFromFile(
    File file, {
    bool createSafetyBackup = true,
  }) async {
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Backup file is not valid');
    }
    final map = Map<String, dynamic>.from(decoded);
    final data = map['data'];
    if (data is! Map) {
      throw const FormatException('Backup file is not valid');
    }

    String? safetyBackupPath;
    if (createSafetyBackup) {
      safetyBackupPath =
          await backupToFile(prefix: 'cropbook_pre_restore_backup');
    }

    await importAll(Map<String, dynamic>.from(data), clearExisting: false);
    await _restoreProfileIfPresent(map['profile']);
    await _restoreExpensesIfPresent(map['expenses']);

    return safetyBackupPath ?? '';
  }

  static Future<void> _restoreProfileIfPresent(Object? rawProfile) async {
    if (rawProfile is! Map) return;
    final profile = Map<String, dynamic>.from(rawProfile);
    try {
      if (Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null) {
        final uid = FirebaseAuth.instance.currentUser!.uid;
        final existing = await UserProfileService.read(uid) ?? <String, dynamic>{};
        final merged = <String, dynamic>{...existing, ...profile};
        merged['uid'] = uid;
        merged['email'] = (existing['email'] ?? profile['email'] ?? '').toString();
        merged['createdAt'] = existing['createdAt'] ?? profile['createdAt'];
        merged['updatedAt'] = DateTime.now().toUtc().toIso8601String();
        await UserProfileService.update(uid, merged);
        return;
      }
      final phone = (profile['phone'] ?? '').toString();
      if (phone.isEmpty) return;
      final store = await CloudStore.getInstance();
      final key = 'user_$phone';
      final existingRaw = store.getString(key);
      Map<String, dynamic> existing = {};
      if (existingRaw != null && existingRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(existingRaw);
          if (decoded is Map) existing = Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      final merged = <String, dynamic>{...existing, ...profile};
      await store.setString(key, jsonEncode(merged));
      if (store.getString('logged_in_phone') == null) {
        await store.setString('logged_in_phone', phone);
      }
    } catch (_) {
      // Profile restore is best-effort; store data restore already completed.
    }
  }

  static Future<void> _restoreExpensesIfPresent(Object? rawExpenses) async {
    if (rawExpenses is! List) return;
    for (final item in rawExpenses) {
      if (item is! Map) continue;
      final expense = Map<String, dynamic>.from(item);
      final id = (expense['id'] ?? '').toString();
      final title = (expense['title'] ?? expense['note'] ?? '').toString().trim();
      final amount = (expense['amount'] as num?)?.toDouble();
      final category = (expense['category'] ?? '').toString().trim();
      final fieldName = (expense['fieldName'] ?? '').toString();
      final date = (expense['date'] ?? '').toString().trim();
      final paidBy = (expense['paidBy'] ?? 'Cash').toString();
      final note = (expense['note'] ?? '').toString();
      if (amount == null || category.isEmpty || date.isEmpty) continue;
      try {
        if (id.isNotEmpty) {
          final existing = await ExpenseStore.loadExpenses();
          final alreadyExists = existing.any((e) => (e['id'] ?? '').toString() == id);
          if (alreadyExists) {
            await ExpenseStore.updateExpense(
              id: id,
              amount: amount,
              category: category,
              fieldName: fieldName,
              date: date,
              paidBy: paidBy,
              note: note,
              title: title.isEmpty ? note : title,
            );
            continue;
          }
        }
        final existsByTitle = title.isNotEmpty &&
            await ExpenseStore.hasDuplicateTitle(title);
        if (existsByTitle) continue;
        await ExpenseStore.addExpense(
          amount: amount,
          category: category,
          fieldName: fieldName,
          date: date,
          paidBy: paidBy,
          note: note,
          title: title.isEmpty ? note : title,
        );
      } catch (_) {
        // Skip invalid/conflicting expense; do not block remaining restore.
      }
    }
  }

  static Future<void> clearAll() async {
    final store = await CloudStore.getInstance();
    await store.clear();
  }
}
