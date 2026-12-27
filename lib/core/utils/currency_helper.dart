import 'package:intl/intl.dart';

/// Formats money and Rupee amounts for the whole app.
///
/// Pakistan uses the Rupee (PKR). Farmers read clean grouped numbers such as
/// "Rs 240,000" better than many decimals, so amounts are rounded by default.
class CurrencyHelper {
  static const String defaultSymbol = 'Rs';

  /// Formats [value] with thousands separators, optionally with a symbol.
  ///
  ///   format(240000)        -> "240,000"
  ///   formatPkr(240000)     -> "Rs 240,000"
  static String format(num value, {String symbol = '', int decimals = 0}) {
    final formatter = NumberFormat(
      decimals > 0 ? '#,##0.${'#' * decimals}' : '#,##0',
      'en',
    );
    final text = formatter.format(value);
    return symbol.isEmpty ? text : '$symbol $text';
  }

  /// Formats a Rupee amount: "Rs 240,000".
  static String formatPkr(num value, {int decimals = 0}) =>
      format(value, symbol: defaultSymbol, decimals: decimals);
}
