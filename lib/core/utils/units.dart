/// Area and yield unit conversions used across the app.
///
/// Land is always stored as acres in the user profile. Field areas may be
/// entered in Acres, Kanal or Hectare, so every "per acre" calculation must
/// convert first.
class Units {
  /// How many acres one unit represents.
  static const Map<String, double> _acresPerUnit = {
    'acre': 1.0,
    'acres': 1.0,
    'kanal': 0.125, // 1 acre = 8 kanal
    'kanals': 0.125,
    'marla': 0.00625, // 1 acre = 160 marla (20 marla = 1 kanal)
    'marlas': 0.00625,
    'hectare': 2.47105,
    'hectares': 2.47105,
  };

  /// Converts [value] in [unit] to acres.
  static double toAcres(double value, String unit) {
    final factor = _acresPerUnit[unit.trim().toLowerCase()] ?? 1.0;
    return value * factor;
  }

  /// Converts an acre amount to [unit].
  static double fromAcres(double acres, String unit) {
    final factor = _acresPerUnit[unit.trim().toLowerCase()] ?? 1.0;
    return acres / factor;
  }

  /// Kilograms in one maund (standard in Punjab).
  static const double kgPerMaund = 40;

  /// Converts [value] in a yield [unit] to maund.
  static double yieldToMaund(double value, String unit) {
    switch (unit.trim().toLowerCase()) {
      case 'kg':
        return value / kgPerMaund;
      case 'ton':
      case 'tons':
      case 'tonne':
      case 'tonnes':
        return value * 1000 / kgPerMaund;
      case 'maund':
      case 'maunds':
      default:
        return value;
    }
  }
}
