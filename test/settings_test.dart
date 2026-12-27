import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/database/local_database.dart';
import 'package:cropbook/core/localization/app_strings.dart';
import 'package:cropbook/core/utils/currency_helper.dart';
import 'package:cropbook/core/utils/date_helpers.dart';
import 'package:cropbook/core/utils/demo_data.dart';
import 'package:cropbook/core/utils/field_store.dart';
import 'package:cropbook/core/utils/settings_store.dart';
import 'package:cropbook/core/utils/user_store.dart';
import 'package:cropbook/core/utils/validators.dart';

const _phone = '3001234567';

void main() {
  group('AppStrings', () {
    test('returns English and Urdu translations', () {
      const en = AppStrings(Locale('en'));
      const ur = AppStrings(Locale('ur'));

      expect(en.t('nav_home'), 'Home');
      expect(ur.t('nav_home'), 'ہوم');
      expect(ur.isUrdu, isTrue);
      expect(en.isUrdu, isFalse);
    });

    test('falls back to English for a missing key', () {
      const ur = AppStrings(Locale('ur'));
      expect(ur.t('this_key_does_not_exist'), 'this_key_does_not_exist');
    });
  });

  group('CurrencyHelper', () {
    test('groups thousands and adds the Rupee symbol', () {
      expect(CurrencyHelper.format(240000), '240,000');
      expect(CurrencyHelper.formatPkr(240000), 'Rs 240,000');
      expect(CurrencyHelper.format(-5000), '-5,000');
    });
  });

  group('DateHelpers', () {
    test('formats and parses the stored date format', () {
      final d = DateTime(2026, 3, 5);
      expect(DateHelpers.format(d), '05 Mar 2026');
      expect(DateHelpers.parse('05 Mar 2026'), d);
      expect(DateHelpers.parse('nonsense'), isNull);
    });

    test('daysSince counts whole days and returns null when unparseable', () {
      final today = DateHelpers.format(DateTime.now());
      expect(DateHelpers.daysSince(today), 0);

      final tenAgo = DateHelpers.format(
          DateTime.now().subtract(const Duration(days: 10)));
      expect(DateHelpers.daysSince(tenAgo), 10);

      expect(DateHelpers.daysSince(''), isNull);
      expect(DateHelpers.daysSince('not a date'), isNull);
    });
  });

  group('Validators', () {
    test('rejects empty and accepts valid values', () {
      expect(Validators.required(''), isNotNull);
      expect(Validators.required('ok'), isNull);
      expect(Validators.phone('03001234567'), isNull);
      expect(Validators.phone('123'), isNotNull);
      expect(Validators.number('0'), isNotNull);
      expect(Validators.number('0', allowZero: true), isNull);
    });
  });

  group('SettingsStore', () {
    test('saves and loads language, theme and PIN', () async {
      SharedPreferences.setMockInitialValues({});

      expect(await SettingsStore.language(), 'en');
      await SettingsStore.setLanguage('ur');
      expect(await SettingsStore.language(), 'ur');

      await SettingsStore.setThemeMode('dark');
      expect(await SettingsStore.themeMode(), 'dark');

      await SettingsStore.setPin('1234');
      expect(await SettingsStore.pinEnabled(), isTrue);
      expect(await SettingsStore.verifyPin('1234'), isTrue);
      expect(await SettingsStore.verifyPin('0000'), isFalse);
      // The PIN must never be readable back from storage.
      expect(await SettingsStore.pinHash(), isNotNull);
      expect(await SettingsStore.pinHash(), isNot('1234'));

      await SettingsStore.setPin(null);
      expect(await SettingsStore.pinEnabled(), isFalse);
      expect(await SettingsStore.verifyPin('1234'), isFalse);
    });

    test('upgrades a legacy plain-text PIN so it keeps working', () async {
      SharedPreferences.setMockInitialValues({
        'settings_pin_code': '1234',
        'settings_pin_enabled': true,
      });

      await SettingsStore.migrateLegacyPin();

      expect(await SettingsStore.pinEnabled(), isTrue);
      expect(await SettingsStore.verifyPin('1234'), isTrue);
      expect(await SettingsStore.verifyPin('9999'), isFalse);
      expect(await SettingsStore.pinHash(), isNot('1234'));
    });
  });

  group('UserStore password hashing', () {
    test('never stores the raw password and still logs in', () async {
      SharedPreferences.setMockInitialValues({});

      final ok = await UserStore.registerUser(
        fullName: 'Ali',
        phone: _phone,
        farmName: 'Green Farm',
        location: 'Sahiwal',
        landAcres: 5,
        password: 'secret123',
      );
      expect(ok, isTrue);

      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('user_$_phone')!;
      expect(stored.contains('secret123'), isFalse);
      expect(stored.contains('passwordHash'), isTrue);

      expect(
        await UserStore.login(phone: _phone, password: 'secret123'),
        isNull,
      );
      expect(
        await UserStore.login(phone: _phone, password: 'wrong'),
        'Incorrect password',
      );
    });

    test('upgrades a legacy plain-text record on next login', () async {
      SharedPreferences.setMockInitialValues({
        'user_$_phone': jsonEncode({
          'fullName': 'Ali',
          'phone': _phone,
          'password': 'secret123',
        }),
      });

      expect(
        await UserStore.login(phone: _phone, password: 'secret123'),
        isNull,
      );

      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('user_$_phone')!;
      expect(stored.contains('"password"'), isFalse);
      expect(stored.contains('passwordHash'), isTrue);
    });

    test('changePassword requires the current password', () async {
      SharedPreferences.setMockInitialValues({});
      await UserStore.registerUser(
        fullName: 'Ali',
        phone: _phone,
        farmName: 'Green Farm',
        location: 'Sahiwal',
        landAcres: 5,
        password: 'oldpass1',
      );
      await UserStore.login(phone: _phone, password: 'oldpass1');

      expect(
        await UserStore.changePassword(
            currentPassword: 'wrong', newPassword: 'newpass1'),
        'Current password is incorrect',
      );

      expect(
        await UserStore.changePassword(
            currentPassword: 'oldpass1', newPassword: 'newpass1'),
        isNull,
      );

      expect(
        await UserStore.login(phone: _phone, password: 'newpass1'),
        isNull,
      );
      expect(
        await UserStore.login(phone: _phone, password: 'oldpass1'),
        'Incorrect password',
      );
    });

    test('verifyCurrentPassword returns true for the current password', () async {
      SharedPreferences.setMockInitialValues({});
      await UserStore.registerUser(
        fullName: 'Ali',
        phone: _phone,
        farmName: 'Green Farm',
        location: 'Sahiwal',
        landAcres: 5,
        password: 'secret123',
      );
      await UserStore.login(phone: _phone, password: 'secret123');
      expect(await UserStore.verifyCurrentPassword('secret123'), isTrue);
      expect(await UserStore.verifyCurrentPassword('wrong'), isFalse);
    });
  });

  group('LocalDatabase', () {
    test('exports and restores CropBook-owned keys and ignores unrelated prefs',
        () async {
      SharedPreferences.setMockInitialValues({
        'settings_language': 'ur',
        'fields_3001': '[{"id":"f1"}]',
        'unrelated_key': 'keep_me',
      });

      final backup = await LocalDatabase.exportAll();
      expect(backup['settings_language'], 'ur');
      expect(backup['fields_3001'], '[{"id":"f1"}]');
      expect(backup.containsKey('unrelated_key'), isFalse);

      await LocalDatabase.clearAll();
      final afterClear = await LocalDatabase.exportAll();
      expect(afterClear, isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('unrelated_key'), 'keep_me');

      await LocalDatabase.importAll({
        ...backup,
        'unrelated_key': 'should_not_restore',
      });
      final restored = await LocalDatabase.exportAll();
      expect(restored['settings_language'], 'ur');
      expect(restored['fields_3001'], '[{"id":"f1"}]');
      expect(prefs.getString('unrelated_key'), 'keep_me');
    });
  });

  group('DemoDataService', () {
    test('loads then removes demo records without touching real data',
        () async {
      SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});

      // A real field the farmer added themselves.
      await FieldStore.addField(
        name: 'Real Field',
        area: 2,
        unit: 'Acres',
        soilType: 'Loamy',
        waterSource: 'Canal',
        crop: 'Wheat',
        status: 'Growing',
        daysGrown: 0,
        daysTotal: 120,
      );

      expect(await DemoDataService.load(), isTrue);
      expect((await FieldStore.loadFields()).length, 3); // 1 real + 2 demo

      await DemoDataService.delete();
      final remaining = await FieldStore.loadFields();
      expect(remaining.length, 1);
      expect(remaining.first['name'], 'Real Field');
    });
  });
}
