import 'dart:convert';
import '../services/cloud_store.dart';

import 'user_store.dart';

/// One mandi price for a commodity.
///
/// AMIS Punjab publishes wholesale prices in rupees per **quintal** (100 kg)
/// as `Min`, `Max` and `FQP` (Fair Average Quality). A maund is 40 kg, so the
/// farmer-facing maund price is `quintal × 0.4`.
///
/// [manual] marks a price the farmer typed in themselves (AMIS may not cover
/// their crop or their mandi).
class MarketRate {
  final String id;
  final String commodity;
  final String category;
  final double? minQ;
  final double? maxQ;
  final double fqpQ;
  final bool manual;
  final DateTime? updatedAt;

  const MarketRate({
    this.id = '',
    required this.commodity,
    this.category = '',
    this.minQ,
    this.maxQ,
    required this.fqpQ,
    this.manual = false,
    this.updatedAt,
  });

  static const double maundKg = 40;
  static const double quintalKg = 100;

  /// Rupees per maund (40 kg) for the FQP price.
  double get fqpMaund => fqpQ * (maundKg / quintalKg);

  double? get minMaund => minQ == null ? null : minQ! * (maundKg / quintalKg);

  double? get maxMaund => maxQ == null ? null : maxQ! * (maundKg / quintalKg);

  MarketRate copyWith({
    String? commodity,
    String? category,
    double? fqpQ,
    DateTime? updatedAt,
  }) {
    return MarketRate(
      id: id,
      commodity: commodity ?? this.commodity,
      category: category ?? this.category,
      minQ: minQ,
      maxQ: maxQ,
      fqpQ: fqpQ ?? this.fqpQ,
      manual: manual,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'commodity': commodity,
        'category': category,
        'minQ': minQ,
        'maxQ': maxQ,
        'fqpQ': fqpQ,
        'manual': manual,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory MarketRate.fromJson(Map<String, dynamic> j) => MarketRate(
        id: (j['id'] ?? '').toString(),
        commodity: (j['commodity'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        minQ: (j['minQ'] as num?)?.toDouble(),
        maxQ: (j['maxQ'] as num?)?.toDouble(),
        fqpQ: ((j['fqpQ'] ?? 0) as num).toDouble(),
        manual: j['manual'] == true,
        updatedAt: DateTime.tryParse((j['updatedAt'] ?? '').toString()),
      );
}

/// The last board of AMIS prices downloaded for one city, kept on the phone so
/// it can still be shown when there is no internet (fields are often offline).
class MarketBoard {
  final String city;
  final int? cityId;
  final DateTime? syncedAt;
  final List<MarketRate> rates;

  const MarketBoard({
    required this.city,
    this.cityId,
    this.syncedAt,
    this.rates = const [],
  });
}

/// Stores the market-rate board and the farmer's manual prices, per user.
/// Keys:
///   market_rates_board_<phone>   → JSON {city, cityId, syncedAt, rates}
///   market_rates_manual_<phone>  → JSON list of manual rates
class MarketRateStore {
  /// How long a downloaded board counts as fresh before the screen suggests a
  /// refresh. Mandi prices change once a day, so six hours is plenty.
  static const Duration cacheTtl = Duration(hours: 6);

  static int _seq = 0;

  static String _boardKey(String phone) => 'market_rates_board_$phone';

  static String _manualKey(String phone) => 'market_rates_manual_$phone';

  // ===========================================================
  // AMIS BOARD (offline cache)
  // ===========================================================
  static Future<MarketBoard?> loadBoard() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return null;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_boardKey(phone));
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = decoded.cast<String, dynamic>();
      final rates = <MarketRate>[];
      final rows = map['rates'];
      if (rows is List) {
        for (final row in rows) {
          if (row is Map) {
            rates.add(MarketRate.fromJson(row.cast<String, dynamic>()));
          }
        }
      }
      return MarketBoard(
        city: (map['city'] ?? '').toString(),
        cityId: (map['cityId'] as num?)?.toInt(),
        syncedAt: DateTime.tryParse((map['syncedAt'] ?? '').toString()),
        rates: rates,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveBoard({
    required String city,
    int? cityId,
    required List<MarketRate> rates,
    DateTime? syncedAt,
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _boardKey(phone),
      jsonEncode({
        'city': city,
        'cityId': cityId,
        'syncedAt': (syncedAt ?? DateTime.now()).toIso8601String(),
        'rates': rates.map((r) => r.toJson()).toList(),
      }),
    );
  }

  static Future<void> clearBoard() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.remove(_boardKey(phone));
  }

  // ===========================================================
  // MANUAL PRICES
  // ===========================================================
  static Future<List<MarketRate>> loadManual() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_manualKey(phone));
    if (raw == null) return [];
    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => MarketRate.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      list.sort((a, b) {
        final da = a.updatedAt;
        final db = b.updatedAt;
        if (da != null && db != null) {
          final byDate = db.compareTo(da);
          if (byDate != 0) return byDate;
        } else if (da == null && db != null) {
          return 1;
        } else if (da != null && db == null) {
          return -1;
        }
        // Same instant: the later id was added last, so show it first.
        return b.id.compareTo(a.id);
      });
      return list;
    } catch (_) {
      return [];
    }
  }

  /// Adds a farmer-entered price. [fqpQ] is in rupees per quintal (100 kg);
  /// use [fromMaund] to build one from a maund price.
  static Future<MarketRate> addManual({
    required String commodity,
    required double fqpQ,
    String category = '',
    DateTime? date,
  }) async {
    final list = await loadManual();
    final seq = _seq++;
    final rate = MarketRate(
      id: '${DateTime.now().microsecondsSinceEpoch}-$seq',
      commodity: commodity.trim(),
      category: category,
      minQ: fqpQ,
      maxQ: fqpQ,
      fqpQ: fqpQ,
      manual: true,
      updatedAt: date == null
          ? DateTime.now()
          : DateTime(date.year, date.month, date.day),
    );
    list.add(rate);
    await _saveManual(list);
    return rate;
  }

  static Future<void> deleteManual(String id) async {
    final list = await loadManual();
    list.removeWhere((r) => r.id == id);
    await _saveManual(list);
  }

  static Future<void> _saveManual(List<MarketRate> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _manualKey(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  // ===========================================================
  // HELPERS
  // ===========================================================
  /// Converts a maund (40 kg) price to the quintal price that [addManual] and
  /// [MarketRate] store.
  static double fromMaund(double maundPrice) =>
      maundPrice * (MarketRate.quintalKg / MarketRate.maundKg);

  /// Whether [syncedAt] is recent enough to skip a network call.
  static bool isFresh(
    DateTime? syncedAt, {
    Duration ttl = cacheTtl,
    DateTime? now,
  }) {
    if (syncedAt == null) return false;
    final ref = now ?? DateTime.now();
    return ref.difference(syncedAt).abs() <= ttl;
  }
}
