import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';

/// A stock item: a farm input (seed, fertilizer, pesticide), a tool, or
/// harvested produce the farmer keeps at home.
///
/// [quantity] is the amount currently on hand. Every change is recorded as a
/// [StockMove] so the history is never lost. [reorderLevel] is the amount at
/// which the app warns "running low".
class StockItem {
  final String id;
  final String name;
  final String category;
  final double quantity;
  final String unit;
  final double reorderLevel;
  final double costPerUnit;
  final String note;
  final String updatedAt;

  const StockItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    this.reorderLevel = 0,
    this.costPerUnit = 0,
    this.note = '',
    this.updatedAt = '',
  });

  bool get isLow => reorderLevel > 0 && quantity <= reorderLevel;

  double get value => quantity * costPerUnit;

  StockItem copyWith({
    String? name,
    String? category,
    double? quantity,
    String? unit,
    double? reorderLevel,
    double? costPerUnit,
    String? note,
    String? updatedAt,
  }) {
    return StockItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'reorderLevel': reorderLevel,
        'costPerUnit': costPerUnit,
        'note': note,
        'updatedAt': updatedAt,
      };

  factory StockItem.fromJson(Map<String, dynamic> j) => StockItem(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        category: (j['category'] ?? 'Other').toString(),
        quantity: ((j['quantity'] ?? 0) as num).toDouble(),
        unit: (j['unit'] ?? 'kg').toString(),
        reorderLevel: ((j['reorderLevel'] ?? 0) as num).toDouble(),
        costPerUnit: ((j['costPerUnit'] ?? 0) as num).toDouble(),
        note: (j['note'] ?? '').toString(),
        updatedAt: (j['updatedAt'] ?? '').toString(),
      );
}

/// A single stock movement: how much came in or went out, and when.
class StockMove {
  final String id;
  final String itemId;
  final bool isIn; // true = stock in (arrived), false = stock out (used)
  final double quantity;
  final String date;
  final String note;

  const StockMove({
    required this.id,
    required this.itemId,
    required this.isIn,
    required this.quantity,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'isIn': isIn,
        'quantity': quantity,
        'date': date,
        'note': note,
      };

  factory StockMove.fromJson(Map<String, dynamic> j) => StockMove(
        id: (j['id'] ?? '').toString(),
        itemId: (j['itemId'] ?? '').toString(),
        isIn: j['isIn'] == true,
        quantity: ((j['quantity'] ?? 0) as num).toDouble(),
        date: (j['date'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the farmer's stock (inventory) on the phone, per user.
class StockStore {
  static String _key(String phone) => 'stock_$phone';
  static String _movesKey(String phone) => 'stock_moves_$phone';

  static int _seq = 0;

  static const List<String> categories = [
    'Seed',
    'Fertilizer',
    'Pesticide',
    'Tool',
    'Produce',
    'Other',
  ];

  static const List<String> units = ['kg', 'bag', 'litre', 'maund', 'piece'];

  static Future<List<StockItem>> loadItems() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => StockItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _saveItems(List<StockItem> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<StockMove>> loadMoves() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_movesKey(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => StockMove.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _saveMoves(List<StockMove> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _movesKey(phone),
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  /// Adds a new item and returns the stored copy (with its id).
  static Future<StockItem> addItem({
    required String name,
    required String category,
    required double quantity,
    required String unit,
    double reorderLevel = 0,
    double costPerUnit = 0,
    String note = '',
  }) async {
    final list = await loadItems();
    final seq = _seq++;
    final id = '${DateTime.now().microsecondsSinceEpoch}-$seq';
    final item = StockItem(
      id: id,
      name: name.trim(),
      category: category,
      quantity: quantity,
      unit: unit,
      reorderLevel: reorderLevel,
      costPerUnit: costPerUnit,
      note: note.trim(),
      updatedAt: DateTime.now().toIso8601String(),
    );
    list.add(item);
    await _saveItems(list);
    return item;
  }

  static Future<void> updateItem(StockItem item) async {
    final list = await loadItems();
    final index = list.indexWhere((e) => e.id == item.id);
    if (index == -1) return;
    list[index] = item.copyWith(updatedAt: DateTime.now().toIso8601String());
    await _saveItems(list);
  }

  /// Removes an item and its movement history.
  static Future<void> deleteItem(String id) async {
    final list = await loadItems();
    list.removeWhere((e) => e.id == id);
    await _saveItems(list);

    final moves = await loadMoves();
    moves.removeWhere((m) => m.itemId == id);
    await _saveMoves(moves);
  }

  /// Records a stock movement and updates the item's on-hand quantity.
  ///
  /// Stock-out never drops below zero. Returns the updated item, or null when
  /// the item no longer exists.
  static Future<StockItem?> move(
    String id, {
    required bool isIn,
    required double quantity,
    required String date,
    String note = '',
  }) async {
    final list = await loadItems();
    final index = list.indexWhere((e) => e.id == id);
    if (index == -1) return null;

    final current = list[index];
    final next = isIn
        ? current.quantity + quantity
        : (current.quantity - quantity).clamp(0, double.infinity).toDouble();

    final updated = current.copyWith(
      quantity: next.toDouble(),
      updatedAt: DateTime.now().toIso8601String(),
    );
    list[index] = updated;
    await _saveItems(list);

    final moves = await loadMoves();
    final seq = _seq++;
    moves.add(StockMove(
      id: '${DateTime.now().microsecondsSinceEpoch}-$seq',
      itemId: id,
      isIn: isIn,
      quantity: quantity,
      date: date,
      note: note.trim(),
    ));
    await _saveMoves(moves);

    return updated;
  }

  /// Items at or below their re-order level (needs restocking).
  static Future<List<StockItem>> lowStock() async {
    final list = await loadItems();
    return list.where((e) => e.isLow).toList();
  }

  /// Total value of everything on hand (quantity × cost per unit).
  static Future<double> totalValue() async {
    final list = await loadItems();
    double total = 0;
    for (final e in list) {
      total += e.value;
    }
    return total;
  }
}
