import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/localization/app_strings.dart';
import 'package:cropbook/core/utils/market_rates_service.dart';
import 'package:cropbook/core/utils/market_rates_store.dart';

const _phone = '3001234567';

/// A trimmed copy of the AMIS Punjab price table: header row, two category
/// headings, rows with prices, a row with all `-` (no trade that day) and a
/// commodity name mixing English and garbled Urdu in brackets.
const _amisFixture = '''
<div id="ctl00_cphPage_Grd"><table border='0'>
<tr style="background-color:#FFFFE0;"><td>&nbsp;Dated:19-10-2026</td><td>&nbsp;Graph</td><td>&nbsp;Min</td><td>&nbsp;Max</td><td>&nbsp;FQP</td><td>&nbsp;Quantity</td></tr>
<tr><td colspan="6">Grains</td></tr>
<tr><td>&nbsp;<b>1&nbsp;<a href='x'>Wheat</a></b></td><td>&nbsp;<a href="y">Graph</a></td><td>&nbsp;50000</td><td>&nbsp;80000</td><td>&nbsp;65000</td><td>&nbsp;-</td></tr>
<tr><td>&nbsp;<b>2&nbsp;<a href='x'>Rice Basmati Super (New)</a></b></td><td>&nbsp;</td><td>&nbsp;30500</td><td>&nbsp;30500</td><td>&nbsp;30500</td><td>&nbsp;-</td></tr>
<tr><td>&nbsp;<b>3&nbsp;<a href='x'>Rice (IRRI)</a></b></td><td>&nbsp;</td><td>&nbsp;-</td><td>&nbsp;-</td><td>&nbsp;-</td><td>&nbsp;-</td></tr>
<tr><td colspan="6">Vegetables</td></tr>
<tr><td>&nbsp;<b>4&nbsp;<a href='x'>Potato Fresh</a></b></td><td>&nbsp;</td><td>&nbsp;3000</td><td>&nbsp;4000</td><td>&nbsp;3500</td><td>&nbsp;-</td></tr>
</table></div>
''';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  group('MarketRateService.parseBoard', () {
    test('scrapes prices, skips empty rows and keeps categories', () {
      final rates = MarketRateService.parseBoard(_amisFixture);

      final wheat = rates.firstWhere((r) => r.commodity == 'Wheat');
      expect(wheat.category, 'Grains');
      expect(wheat.minQ, 50000);
      expect(wheat.maxQ, 80000);
      expect(wheat.fqpQ, 65000);

      final rice = rates
          .firstWhere((r) => r.commodity == 'Rice Basmati Super (New)');
      expect(rice.fqpQ, 30500);

      // Rice (IRRI) had no price that day and is skipped.
      expect(rates.any((r) => r.commodity == 'Rice (IRRI)'), isFalse);

      final potato = rates.firstWhere((r) => r.commodity == 'Potato Fresh');
      expect(potato.category, 'Vegetables');
      expect(rates, hasLength(3));
    });

    test('converts quintal prices to maund (40 kg)', () {
      final wheat = MarketRateService.parseBoard(_amisFixture)
          .firstWhere((r) => r.commodity == 'Wheat');
      expect(wheat.fqpMaund, 26000);
      expect(wheat.minMaund, 20000);
      expect(wheat.maxMaund, 32000);
    });

    test('drops garbled parenthetical text but keeps ASCII ones', () {
      const html = '<div id="ctl00_cphPage_Grd"><table>'
          '<tr><td>1&nbsp;Lady Finger/Okra (\u06be\u06cc)</td><td>G</td>'
          '<td>100</td><td>200</td><td>150</td><td>-</td></tr>'
          '<tr><td>2&nbsp;Rice (IRRI)</td><td>G</td>'
          '<td>90</td><td>95</td><td>92</td><td>-</td></tr>'
          '</table></div>';
      final rates = MarketRateService.parseBoard(html);
      expect(rates, hasLength(2));
      expect(rates.first.commodity, 'Lady Finger/Okra');
      expect(rates.last.commodity, 'Rice (IRRI)');
    });

    test('the city list has unique ids and known mandis', () {
      final ids = MarketRateService.cities.map((c) => c.id).toSet();
      expect(ids.length, MarketRateService.cities.length);
      expect(MarketRateService.cityByName('Lahore')!.id, 1);
      expect(MarketRateService.cityByName('No Such Mandi'), isNull);
    });
  });

  group('MarketRateStore', () {
    test('board round-trips and reports freshness', () async {
      final now = DateTime.now();
      await MarketRateStore.saveBoard(
        city: 'Lahore',
        cityId: 1,
        syncedAt: now,
        rates: const [
          MarketRate(
            commodity: 'Wheat',
            category: 'Grains',
            minQ: 50000,
            maxQ: 80000,
            fqpQ: 65000,
          ),
        ],
      );

      final board = await MarketRateStore.loadBoard();
      expect(board, isNotNull);
      expect(board!.city, 'Lahore');
      expect(board.cityId, 1);
      expect(board.rates.single.commodity, 'Wheat');
      expect(board.rates.single.fqpMaund, 26000);

      expect(MarketRateStore.isFresh(board.syncedAt), isTrue);
      expect(
        MarketRateStore.isFresh(now.subtract(const Duration(days: 2))),
        isFalse,
      );
      expect(MarketRateStore.isFresh(null), isFalse);
    });

    test('manual prices add, list newest first and delete', () async {
      final onion = await MarketRateStore.addManual(
        commodity: 'Onion',
        fqpQ: MarketRateStore.fromMaund(1000),
      );
      await MarketRateStore.addManual(
        commodity: 'Wheat',
        fqpQ: MarketRateStore.fromMaund(3200),
      );

      var list = await MarketRateStore.loadManual();
      expect(list, hasLength(2));
      expect(list.every((r) => r.manual), isTrue);
      expect(list.first.commodity, 'Wheat');

      await MarketRateStore.deleteManual(onion.id);
      list = await MarketRateStore.loadManual();
      expect(list.single.commodity, 'Wheat');
      expect(list.single.fqpMaund, closeTo(3200, 0.01));
    });

    test('fromMaund converts a maund price to quintals', () {
      expect(MarketRateStore.fromMaund(1000), 2500);
      expect(MarketRateStore.fromMaund(3200), 8000);
    });

    test('clearing the board removes it', () async {
      await MarketRateStore.saveBoard(
        city: 'Lahore',
        cityId: 1,
        rates: const [MarketRate(commodity: 'Wheat', fqpQ: 65000)],
      );
      await MarketRateStore.clearBoard();
      expect(await MarketRateStore.loadBoard(), isNull);
    });
  });

  test('market strings exist in both languages', () {
    const en = AppStrings(Locale('en'));
    const ur = AppStrings(Locale('ur'));
    expect(en.t('market_title'), 'Market rates');
    expect(en.t('market_per_maund'), 'per maund');
    expect(ur.t('market_title'), isNot('market_title'));
    expect(ur.t('market_add'), isNot('market_add'));
    expect(ur.t('market_refresh'), isNot('market_refresh'));
    expect(ur.t('market_none'), isNot('market_none'));
  });
}
