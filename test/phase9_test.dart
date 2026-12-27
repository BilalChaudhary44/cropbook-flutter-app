import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/localization/app_strings.dart';
import 'package:cropbook/core/utils/date_helpers.dart';
import 'package:cropbook/core/utils/season_store.dart';

const _phone = '3001234567';

Season _season(String id, String name, DateTime from, DateTime to) => Season(
      id: id,
      name: name,
      type: 'Rabi',
      startDate: DateHelpers.format(from),
      endDate: DateHelpers.format(to),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  test('suggestions build Rabi, Kharif and Zaid ranges', () {
    final seasons = SeasonStore.suggestions(now: DateTime(2026, 10, 19));
    final rabi = seasons.firstWhere((s) => s.type == 'Rabi');
    final kharif = seasons.firstWhere((s) => s.type == 'Kharif');
    final zaid = seasons.firstWhere((s) => s.type == 'Zaid');

    expect(rabi.name, 'Rabi 2026-27');
    expect(rabi.start, DateTime(2026, 10, 1));
    expect(rabi.end, DateTime(2027, 3, 31));
    expect(kharif.start, DateTime(2026, 4, 1));
    expect(kharif.end, DateTime(2026, 9, 30));
    expect(zaid.start, DateTime(2026, 3, 1));
    expect(zaid.end, DateTime(2026, 6, 30));
  });

  test('currentSuggestion picks Rabi in October and Kharif in June', () {
    expect(SeasonStore.currentSuggestion(now: DateTime(2026, 10, 1)).type,
        'Rabi');
    expect(SeasonStore.currentSuggestion(now: DateTime(2026, 1, 15)).name,
        'Rabi 2025-26');
    expect(SeasonStore.currentSuggestion(now: DateTime(2026, 6, 1)).type,
        'Kharif');
  });

  test('a season knows whether a date falls inside it', () {
    final rabi = _season(
      's1',
      'Rabi 2026-27',
      DateTime(2026, 10, 1),
      DateTime(2027, 3, 31),
    );
    expect(rabi.contains(DateTime(2026, 12, 1)), isTrue);
    expect(rabi.contains(DateTime(2026, 9, 30)), isFalse);
    expect(rabi.contains(DateTime(2027, 4, 1)), isFalse);
  });

  test('JSON round-trip keeps every field', () {
    const season = Season(
      id: 's1',
      name: 'Rabi 2026-27',
      type: 'Rabi',
      startDate: '01 Oct 2026',
      endDate: '31 Mar 2027',
      note: 'Wheat',
    );
    final copy = Season.fromJson(season.toJson());
    expect(copy.id, season.id);
    expect(copy.name, season.name);
    expect(copy.type, season.type);
    expect(copy.startDate, season.startDate);
    expect(copy.endDate, season.endDate);
    expect(copy.note, season.note);
  });

  test('adding a season makes it current until another is chosen', () async {
    expect(await SeasonStore.current(), isNull);

    final rabi = await SeasonStore.add(
      name: 'Rabi 2026-27',
      type: 'Rabi',
      startDate: '01 Oct 2026',
      endDate: '31 Mar 2027',
    );
    final kharif = await SeasonStore.add(
      name: 'Kharif 2026',
      type: 'Kharif',
      startDate: '01 Apr 2026',
      endDate: '30 Sep 2026',
    );

    expect((await SeasonStore.current())?.id, rabi.id);
    expect(await SeasonStore.load(), hasLength(2));

    await SeasonStore.setCurrent(kharif.id);
    expect((await SeasonStore.current())?.id, kharif.id);
  });

  test('seasons load newest first', () async {
    await SeasonStore.add(
      name: 'Kharif 2025',
      type: 'Kharif',
      startDate: '01 Apr 2025',
      endDate: '30 Sep 2025',
    );
    await SeasonStore.add(
      name: 'Rabi 2026-27',
      type: 'Rabi',
      startDate: '01 Oct 2026',
      endDate: '31 Mar 2027',
    );
    await SeasonStore.add(
      name: 'Kharif 2026',
      type: 'Kharif',
      startDate: '01 Apr 2026',
      endDate: '30 Sep 2026',
    );

    final names = (await SeasonStore.load()).map((s) => s.name).toList();
    expect(names, ['Rabi 2026-27', 'Kharif 2026', 'Kharif 2025']);
  });

  test('updating a season keeps its id and changes the fields', () async {
    final season = await SeasonStore.add(
      name: 'Rabi 2026',
      type: 'Rabi',
      startDate: '01 Oct 2026',
      endDate: '31 Mar 2027',
    );
    await SeasonStore.update(season.copyWith(name: 'Rabi 2026-27'));

    final loaded = (await SeasonStore.load()).single;
    expect(loaded.id, season.id);
    expect(loaded.name, 'Rabi 2026-27');
  });

  test('deleting the current season falls back to the newest one', () async {
    final old = await SeasonStore.add(
      name: 'Kharif 2025',
      type: 'Kharif',
      startDate: '01 Apr 2025',
      endDate: '30 Sep 2025',
    );
    final newest = await SeasonStore.add(
      name: 'Rabi 2026-27',
      type: 'Rabi',
      startDate: '01 Oct 2026',
      endDate: '31 Mar 2027',
    );
    await SeasonStore.setCurrent(newest.id);

    await SeasonStore.delete(newest.id);
    expect((await SeasonStore.current())?.id, old.id);
    expect(await SeasonStore.load(), hasLength(1));
  });

  test('deleting every season leaves no current season', () async {
    final season = await SeasonStore.add(
      name: 'Rabi 2026-27',
      type: 'Rabi',
      startDate: '01 Oct 2026',
      endDate: '31 Mar 2027',
    );
    await SeasonStore.delete(season.id);
    expect(await SeasonStore.current(), isNull);
    expect(await SeasonStore.load(), isEmpty);
  });

  test('season strings exist in both languages', () {
    const en = AppStrings(Locale('en'));
    const ur = AppStrings(Locale('ur'));
    expect(en.t('seasons'), 'Seasons');
    expect(ur.t('seasons'), isNot('seasons'));
    expect(ur.t('season_current'), isNot('season_current'));
    expect(ur.t('season_type_rabi'), isNot('season_type_rabi'));
    expect(en.t('onb_slide1_title'), 'Track every field');
    expect(ur.t('onb_next'), isNot('onb_next'));
  });
}
