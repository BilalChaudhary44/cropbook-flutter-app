import 'dart:convert';

import 'package:http/http.dart' as http;

import 'market_rates_store.dart';

/// A market (mandi) on the AMIS Punjab price board.
class AmisCity {
  final int id;
  final String name;

  const AmisCity(this.id, this.name);
}

/// Downloads daily wholesale (mandi) prices from **AMIS Punjab** (`amis.pk`),
/// the free government service of the Directorate of Agriculture (Economics &
/// Marketing). No API key is needed and there is no charge.
///
/// The site serves an HTML table (there is no JSON API), so [fetchCity] asks
/// for one city's page and [parseBoard] scrapes the price rows out of it. The
/// parser is kept pure so it can be tested without the network, and every
/// failure is swallowed by the caller so the app can fall back to the last
/// cached board or to the farmer's own manual prices.
class MarketRateService {
  static const String sourceName = 'AMIS Punjab';

  /// One city's page: `searchType=1` lists every commodity for a city.
  /// AMIS is HTTP-only, so `android/app/src/main/res/xml/network_security_config.xml`
  /// allows cleartext for this domain.
  static const String _base = 'http://www.amis.pk/ViewPrices.aspx';

  static const Duration _timeout = Duration(seconds: 15);

  /// The 68 Punjab mandis AMIS publishes. Names are tidied for display; the id
  /// is the value AMIS uses in `commodityId` for a city query.
  static const List<AmisCity> cities = [
    AmisCity(1, 'Lahore'),
    AmisCity(2, 'Faisalabad'),
    AmisCity(3, 'Gujranwala'),
    AmisCity(4, 'Okara'),
    AmisCity(5, 'Sargodha'),
    AmisCity(6, 'Rawalpindi'),
    AmisCity(7, 'Multan'),
    AmisCity(8, 'Rahim Yar Khan'),
    AmisCity(11, 'Kasur'),
    AmisCity(13, 'Sahiwal'),
    AmisCity(14, 'Vehari'),
    AmisCity(15, 'Burewala'),
    AmisCity(17, 'Gujrat'),
    AmisCity(20, 'Bahawalpur'),
    AmisCity(21, 'Toba Tek Singh'),
    AmisCity(23, 'Patoki'),
    AmisCity(24, 'Arifwala'),
    AmisCity(25, 'Jaranwala'),
    AmisCity(26, 'Pakpattan'),
    AmisCity(28, 'Lodhran'),
    AmisCity(30, 'Chistian'),
    AmisCity(31, 'Gujar Khan'),
    AmisCity(32, 'Mailsi'),
    AmisCity(33, 'Kahror Pakka'),
    AmisCity(34, 'Chichawatni'),
    AmisCity(35, 'Dunya Pur'),
    AmisCity(36, 'D.G. Khan'),
    AmisCity(37, 'Chunian'),
    AmisCity(44, 'Gojra'),
    AmisCity(45, 'Kamalia'),
    AmisCity(46, 'Pir Mahal'),
    AmisCity(48, 'Jalalpur Pirwala'),
    AmisCity(49, 'Jahanian'),
    AmisCity(52, 'Ahmadpur East'),
    AmisCity(57, 'Sialkot'),
    AmisCity(58, 'Narowal'),
    AmisCity(59, 'Chakwal'),
    AmisCity(60, 'Jhelum'),
    AmisCity(62, 'Miani'),
    AmisCity(63, 'Rajanpur'),
    AmisCity(64, 'Jhang'),
    AmisCity(66, 'Sadiqabad'),
    AmisCity(68, 'Kot Addu'),
    AmisCity(70, 'Nankana Sahib'),
    AmisCity(71, 'Liaqatpur'),
    AmisCity(72, 'Chack Jhumra'),
    AmisCity(73, 'Summandri'),
    AmisCity(74, 'Tandlianwala'),
    AmisCity(75, 'Mamunkanjan'),
    AmisCity(81, 'Chiniot'),
    AmisCity(82, 'Shorkot'),
    AmisCity(84, 'Kalurkot'),
    AmisCity(87, 'Talagang'),
    AmisCity(95, 'Abdul Hakim'),
    AmisCity(96, 'Pasrur'),
    AmisCity(97, 'Sangla Hill'),
    AmisCity(99, 'Hasan Abdal'),
    AmisCity(104, 'Hafizabad'),
    AmisCity(116, 'Kanganpur'),
    AmisCity(117, 'Khudian'),
    AmisCity(123, 'Sambrial'),
    AmisCity(125, 'Shakargarh'),
    AmisCity(126, 'Hazro'),
    AmisCity(127, 'Srai Alamgir'),
    AmisCity(131, 'Jauharabad'),
    AmisCity(136, 'Qadirpur Rawan'),
    AmisCity(140, 'Taunsa Sharif'),
    AmisCity(142, 'Kot Moman'),
  ];

  static AmisCity? cityByName(String name) {
    final target = name.trim().toLowerCase();
    for (final c in cities) {
      if (c.name.toLowerCase() == target) return c;
    }
    return null;
  }

  /// Downloads and parses the board for [city]. Throws on a network or HTTP
  /// error so the caller can catch it and keep showing the cached board.
  static Future<List<MarketRate>> fetchCity(AmisCity city) async {
    final url = Uri.parse('$_base?searchType=1&commodityId=${city.id}');
    final response = await http.get(url).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('AMIS error: ${response.statusCode}');
    }
    return parseBoard(_decode(response.bodyBytes));
  }

  /// AMIS does not always send a charset, and Dart would then decode as
  /// Latin-1, so decode the bytes as UTF-8 ourselves.
  static String _decode(List<int> bytes) =>
      utf8.decode(bytes, allowMalformed: true);

  // ===========================================================
  // PARSER (pure — no network)
  // ===========================================================
  static final RegExp _rowRe = RegExp(r'<tr[^>]*>(.*?)</tr>', dotAll: true);
  static final RegExp _cellRe = RegExp(r'<td[^>]*>(.*?)</td>', dotAll: true);
  static final RegExp _tagRe = RegExp(r'<[^>]*>');
  static final RegExp _spaceRe = RegExp(r'\s+');
  static final RegExp _leadIndexRe = RegExp(r'^\s*\d+\s*');
  static final RegExp _categoryRe = RegExp(r'^[A-Za-z][A-Za-z &/-]{1,24}$');

  /// Scrapes the AMIS price table out of [html].
  ///
  /// Data rows have six cells — `name | Graph | Min | Max | FQP | Quantity` —
  /// and are in rupees per quintal (100 kg). Single-cell rows name a category
  /// (Grains, Vegetables, Fruits) and are used as section headings. Rows whose
  /// FQP is `-` (no trade that day) are skipped.
  static List<MarketRate> parseBoard(String html) {
    final start = html.indexOf('ctl00_cphPage_Grd');
    final scope = start == -1 ? html : html.substring(start);

    final out = <MarketRate>[];
    var category = '';
    for (final row in _rowRe.allMatches(scope)) {
      final cells = _cellRe
          .allMatches(row.group(1)!)
          .map((m) => _clean(m.group(1)!))
          .toList();
      if (cells.isEmpty) continue;

      if (cells.length < 6) {
        final text = cells.first;
        if (text.isEmpty) continue;
        if (text.toLowerCase().startsWith('dated')) continue;
        if (_categoryRe.hasMatch(text)) category = text;
        continue;
      }

      final name = _cleanName(cells[0]);
      if (name.isEmpty) continue;
      final fqp = _num(cells[4]);
      if (fqp == null) continue;
      out.add(MarketRate(
        commodity: name,
        category: category,
        minQ: _num(cells[2]),
        maxQ: _num(cells[3]),
        fqpQ: fqp,
      ));
    }
    return out;
  }

  /// Strips tags and entities from a table cell and collapses whitespace.
  static String _clean(String cellHtml) {
    final decoded = cellHtml
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;nbsp;', ' ')
        .replaceAll('&#160;', ' ')
        .replaceAll('&amp;', '&');
    return decoded.replaceAll(_tagRe, ' ').replaceAll(_spaceRe, ' ').trim();
  }

  /// `"1&nbsp;Wheat"` → `"Wheat"`; drops parenthetical text that is garbled
  /// (the site mixes English and Urdu in brackets).
  static String _cleanName(String text) {
    var name = text.replaceFirst(_leadIndexRe, '');
    name = name.replaceAllMapped(RegExp(r'\(([^)]*)\)'), (m) {
      final inner = m.group(1)!;
      final hasNonAscii = inner.codeUnits.any((c) => c > 127);
      return hasNonAscii ? '' : m.group(0)!;
    });
    return name.trim();
  }

  static double? _num(String text) {
    final t = text.replaceAll(',', '').trim();
    if (t.isEmpty || t == '-') return null;
    return double.tryParse(t);
  }
}
