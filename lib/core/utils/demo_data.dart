import 'dart:convert';

import '../services/cloud_store.dart';

import 'date_helpers.dart';
import 'user_store.dart';

/// Loads and removes sample ("demo") farm data.
///
/// Every demo record is marked with `demo: true`, so they can be deleted again
/// without touching the farmer's real records. Useful for testing and for
/// showing the app to someone new.
class DemoDataService {
  static const List<String> _kinds = [
    'fields',
    'sowing',
    'fertilizer',
    'irrigation',
    'expenses',
    'harvests',
    'sales',
    'labour',
    'stock',
    'stock_moves',
    'credits',
    'machines',
    'fuel',
    'pests',
    'leases',
  ];

  /// Adds a full set of realistic demo records for the logged-in user.
  /// Returns false if nobody is logged in.
  static Future<bool> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return false;

    final prefs = await CloudStore.getInstance();
    final now = DateTime.now();

    String date(int daysAgo) =>
        DateHelpers.format(now.subtract(Duration(days: daysAgo)));

    final fields = [
      {
        'id': 'demo-f1',
        'name': 'North Field',
        'area': 5,
        'unit': 'Acres',
        'soilType': 'Loamy',
        'waterSource': 'Canal',
        'crop': 'Wheat',
        'variety': 'Faisalabad-2008',
        'status': 'Growing',
        'daysGrown': 60,
        'daysTotal': 140,
        'location': 'Sahiwal',
        'demo': true,
      },
      {
        'id': 'demo-f2',
        'name': 'Tube-well Field',
        'area': 3,
        'unit': 'Acres',
        'soilType': 'Clay',
        'waterSource': 'Tube-well',
        'crop': 'Maize',
        'variety': 'Pioneer-30',
        'status': 'Growing',
        'daysGrown': 40,
        'daysTotal': 110,
        'location': 'Sahiwal',
        'demo': true,
      },
    ];

    final sowing = [
      {
        'id': 'demo-s1',
        'fieldId': 'demo-f1',
        'fieldName': 'North Field',
        'crop': 'Wheat',
        'variety': 'Faisalabad-2008',
        'date': date(60),
        'method': 'Drill',
        'seedQty': 50,
        'rate': 900,
        'treatment': '',
        'cost': 45000,
        'demo': true,
      },
    ];

    final fertilizer = [
      {
        'id': 'demo-ft1',
        'fieldId': 'demo-f1',
        'fieldName': 'North Field',
        'product': 'DAP',
        'date': date(55),
        'quantity': 3,
        'cost': 33000,
        'demo': true,
      },
      {
        'id': 'demo-ft2',
        'fieldId': 'demo-f1',
        'fieldName': 'North Field',
        'product': 'Urea',
        'date': date(35),
        'quantity': 2,
        'cost': 9000,
        'demo': true,
      },
    ];

    final irrigation = [
      {
        'id': 'demo-ir1',
        'fieldId': 'demo-f1',
        'fieldName': 'North Field',
        'source': 'Canal',
        'date': date(45),
        'startTime': '06:00',
        'hours': 5,
        'number': 1,
        'cost': 1500,
        'remarks': 'Good flow',
        'demo': true,
      },
    ];

    final expenses = [
      {
        'id': 'demo-e1',
        'amount': 12000,
        'category': 'Labour',
        'fieldName': 'North Field',
        'date': date(30),
        'paidBy': 'Cash',
        'note': 'Harvest labour (demo)',
        'createdAt': now.toIso8601String(),
        'demo': true,
      },
    ];

    final harvests = [
      {
        'id': 'demo-h1',
        'fieldId': 'demo-f1',
        'fieldName': 'North Field',
        'crop': 'Wheat',
        'date': date(10),
        'moisture': 12,
        'totalYield': 200,
        'unit': 'Maund',
        'storagePlace': 'Home store',
        'labourCost': 0,
        'demo': true,
      },
    ];

    final sales = [
      {
        'id': 'demo-sale1',
        'fieldName': 'North Field',
        'buyer': 'Sahiwal Ginners',
        'quantity': 100,
        'rate': 3900,
        'date': date(5),
        'commissionPercent': 1,
        'gross': 390000,
        'commission': 3900,
        'netAmount': 386100,
        'receivedAmount': 386100,
        'status': 'Paid',
        'note': 'Demo sale',
        'demo': true,
      },
      {
        'id': 'demo-sale2',
        'fieldName': 'North Field',
        'buyer': 'Local Mandi',
        'quantity': 40,
        'rate': 3850,
        'date': date(2),
        'commissionPercent': 1,
        'gross': 154000,
        'commission': 1540,
        'netAmount': 152460,
        'receivedAmount': 100000,
        'status': 'Partial',
        'note': 'Half payment received (demo)',
        'demo': true,
      },
    ];

    final labour = [
      {
        'id': 'demo-l1',
        'worker': 'Akram + 4 men',
        'workType': 'Sowing',
        'fieldName': 'North Field',
        'date': date(58),
        'days': 2,
        'rate': 1500,
        'paid': true,
        'note': 'Seed drilling (demo)',
        'demo': true,
      },
      {
        'id': 'demo-l2',
        'worker': 'Rafiq',
        'workType': 'Weeding',
        'fieldName': 'North Field',
        'date': date(40),
        'days': 3,
        'rate': 1200,
        'paid': false,
        'note': 'Weeding (demo)',
        'demo': true,
      },
    ];

    final stock = [
      {
        'id': 'demo-st1',
        'name': 'Urea',
        'category': 'Fertilizer',
        'quantity': 4,
        'unit': 'bag',
        'reorderLevel': 2,
        'costPerUnit': 4500,
        'note': 'In store (demo)',
        'updatedAt': now.toIso8601String(),
        'demo': true,
      },
      {
        'id': 'demo-st2',
        'name': 'Cotton Seed',
        'category': 'Seed',
        'quantity': 20,
        'unit': 'kg',
        'reorderLevel': 25,
        'costPerUnit': 900,
        'note': 'Low - buy more (demo)',
        'updatedAt': now.toIso8601String(),
        'demo': true,
      },
    ];

    final stockMoves = <Map<String, dynamic>>[];

    final credits = [
      {
        'id': 'demo-c1',
        'person': 'Malik Traders',
        'phone': '',
        'type': 'payable',
        'amount': 25000,
        'paid': 10000,
        'date': date(20),
        'dueDate': date(-15),
        'fieldName': 'North Field',
        'note': 'DAP bought on udhaar (demo)',
        'demo': true,
      },
      {
        'id': 'demo-c2',
        'person': 'Haji Karim',
        'phone': '',
        'type': 'receivable',
        'amount': 40000,
        'paid': 15000,
        'date': date(8),
        'dueDate': '',
        'fieldName': 'North Field',
        'note': 'Wheat sold on credit (demo)',
        'demo': true,
      },
    ];

    final machines = [
      {
        'id': 'demo-m1',
        'name': 'Massey 240',
        'type': 'Tractor',
        'model': 'MF-240',
        'year': 2018,
        'purchaseCost': 1400000,
        'active': true,
        'note': 'Main tractor (demo)',
        'demo': true,
      },
      {
        'id': 'demo-m2',
        'name': 'Water Pump',
        'type': 'Tube well',
        'model': '',
        'year': 2020,
        'purchaseCost': 250000,
        'active': true,
        'note': 'Bore pump (demo)',
        'demo': true,
      },
    ];

    final fuel = [
      {
        'id': 'demo-fu1',
        'machineId': 'demo-m1',
        'date': date(30),
        'litres': 40,
        'ratePerLitre': 280,
        'hours': 8,
        'fieldName': 'North Field',
        'note': 'Ploughing (demo)',
        'demo': true,
      },
      {
        'id': 'demo-fu2',
        'machineId': 'demo-m2',
        'date': date(12),
        'litres': 15,
        'ratePerLitre': 280,
        'hours': 5,
        'fieldName': 'Tube-well Field',
        'note': 'Irrigation run (demo)',
        'demo': true,
      },
    ];

    final pests = [
      {
        'id': 'demo-p1',
        'fieldName': 'North Field',
        'cropName': 'Wheat',
        'pestName': 'Aphid',
        'severity': 'Medium',
        'action': 'Spray',
        'product': 'Confidor',
        'date': date(25),
        'cost': 3500,
        'note': 'Spotted on the edge (demo)',
        'demo': true,
      },
    ];

    final leases = [
      {
        'id': 'demo-le1',
        'landlord': 'Malik Ahmad',
        'phone': '',
        'fieldName': 'Tube-well Field',
        'area': 3,
        'areaUnit': 'acre',
        'type': 'Cash rent',
        'rent': 60000,
        'sharePercent': 0,
        'startDate': date(90),
        'endDate': date(-90),
        'paid': 30000,
        'note': 'Half rent paid (demo)',
        'demo': true,
      },
    ];

    final data = {
      'fields': fields,
      'sowing': sowing,
      'fertilizer': fertilizer,
      'irrigation': irrigation,
      'expenses': expenses,
      'harvests': harvests,
      'sales': sales,
      'labour': labour,
      'stock': stock,
      'stock_moves': stockMoves,
      'credits': credits,
      'machines': machines,
      'fuel': fuel,
      'pests': pests,
      'leases': leases,
    };

    for (final kind in _kinds) {
      final raw = prefs.getString('${kind}_$phone');
      final list = raw == null
          ? <Map<String, dynamic>>[]
          : (jsonDecode(raw) as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();

      final incoming = (data[kind] ?? []).cast<Map<String, dynamic>>();
      // Loading demo data twice must not create duplicate records, so drop any
      // existing record that shares an id with an incoming demo record first.
      final incomingIds = incoming.map((e) => e['id']?.toString()).toSet();
      list.removeWhere((e) => incomingIds.contains(e['id']?.toString()));

      list.addAll(incoming);
      await prefs.setString('${kind}_$phone', jsonEncode(list));
    }

    return true;
  }

  /// Removes every record that was added by [load].
  static Future<void> delete() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();

    for (final kind in _kinds) {
      final raw = prefs.getString('${kind}_$phone');
      if (raw == null) continue;
      final list = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['demo'] != true)
          .toList();
      await prefs.setString('${kind}_$phone', jsonEncode(list));
    }
  }
}
