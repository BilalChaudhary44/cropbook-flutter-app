import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/data/crop_data.dart';
import 'package:cropbook/core/data/tips.dart';
import 'package:cropbook/core/utils/field_store.dart';

const _phone = '3001234567';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  group('FieldStore Phase 2 extras', () {
    test('addField stores the new optional attributes', () async {
      await FieldStore.addField(
        name: 'Field E',
        area: 7.5,
        unit: 'Acres',
        soilType: 'Loamy',
        waterSource: 'Canal',
        crop: 'Wheat',
        status: 'Growing',
        daysGrown: 0,
        daysTotal: 140,
        variety: 'Akbar-19',
        season: 'Rabi',
        sowingDate: '05 Nov 2025',
        expectedHarvest: '25 Mar 2026',
        notes: 'Slightly salty',
        photoPath: '/tmp/x.jpg',
        latitude: 30.1,
        longitude: 73.2,
      );

      final fields = await FieldStore.loadFields();
      expect(fields, hasLength(1));
      final f = fields.first;
      expect(f['variety'], 'Akbar-19');
      expect(f['season'], 'Rabi');
      expect(f['sowingDate'], '05 Nov 2025');
      expect(f['expectedHarvest'], '25 Mar 2026');
      expect(f['notes'], 'Slightly salty');
      expect(f['latitude'], 30.1);
    });

    test('getField finds a field by id and updateField merges changes',
        () async {
      await FieldStore.addField(
        name: 'Field A',
        area: 5,
        unit: 'Acres',
        soilType: 'Loamy',
        waterSource: 'Canal',
        crop: 'Wheat',
        status: 'Growing',
        daysGrown: 0,
        daysTotal: 140,
      );

      final id = (await FieldStore.loadFields()).first['id'] as String;
      final found = await FieldStore.getField(id);
      expect(found, isNotNull);
      expect(found!['name'], 'Field A');

      await FieldStore.updateField(id, {
        'name': 'Field A (north)',
        'status': 'Harvest soon',
        'notes': 'ready',
      });

      final updated = await FieldStore.getField(id);
      expect(updated!['name'], 'Field A (north)');
      expect(updated['status'], 'Harvest soon');
      expect(updated['notes'], 'ready');
      // Untouched keys survive the merge.
      expect(updated['crop'], 'Wheat');
    });

    test('getField returns null for an unknown id', () async {
      expect(await FieldStore.getField('nope'), isNull);
    });
  });

  group('CropLibrary', () {
    test('byName is case-insensitive and finds known crops', () {
      expect(CropLibrary.byName('wheat')?.name, 'Wheat');
      expect(CropLibrary.byName('Cotton')?.season, 'Kharif');
      expect(CropLibrary.byName('not-a-crop'), isNull);
    });

    test('every crop has a name and a positive duration', () {
      for (final c in CropLibrary.all) {
        expect(c.name.isNotEmpty, isTrue);
        expect(c.durationDays, greaterThan(0));
      }
    });

    test('bySeason returns only matching crops', () {
      final rabi = CropLibrary.bySeason('Rabi');
      expect(rabi, isNotEmpty);
      expect(rabi.every((c) => c.season == 'Rabi'), isTrue);
    });
  });

  group('Tips', () {
    test('today always returns a complete tip', () {
      final tip = Tips.today();
      expect(tip.title.isNotEmpty, isTrue);
      expect(tip.body.isNotEmpty, isTrue);
      expect(Tips.all, isNotEmpty);
    });
  });
}
