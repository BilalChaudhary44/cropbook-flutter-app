import 'units.dart';

/// Offline farm calculators — pure maths, no storage, no network.
///
/// Every calculator takes the numbers a farmer already knows (area, seed rate,
/// bag price, diesel price…) and returns the answer in the units they use:
/// acre, maund, kg, Rupees.
class FarmCalculators {
  // ---------------- Seed ----------------

  /// Seed needed (kg) = area (acres) × seed rate (kg/acre).
  static double seedNeededKg({required double areaAcres, required double kgPerAcre}) =>
      areaAcres * kgPerAcre;

  /// Number of seed bags (of [kgPerBag]) needed for the area.
  static double seedBags({
    required double areaAcres,
    required double kgPerAcre,
    double kgPerBag = 50,
  }) {
    if (kgPerBag <= 0) return 0;
    return (areaAcres * kgPerAcre) / kgPerBag;
  }

  /// Total seed cost = bags × bag price (rounded up to whole bags).
  static double seedCost({
    required double areaAcres,
    required double kgPerAcre,
    double kgPerBag = 50,
    required double pricePerBag,
  }) {
    final bags = seedBags(
      areaAcres: areaAcres,
      kgPerAcre: kgPerAcre,
      kgPerBag: kgPerBag,
    );
    return bags.ceilToDouble() * pricePerBag;
  }

  // ---------------- Fertilizer ----------------

  /// Fertilizer bags needed = area (acres) × bags per acre.
  static double fertilizerBags({
    required double areaAcres,
    required double bagsPerAcre,
  }) =>
      areaAcres * bagsPerAcre;

  /// Total fertilizer cost (rounded up to whole bags).
  static double fertilizerCost({
    required double areaAcres,
    required double bagsPerAcre,
    required double pricePerBag,
  }) =>
      fertilizerBags(areaAcres: areaAcres, bagsPerAcre: bagsPerAcre)
          .ceilToDouble() *
      pricePerBag;

  /// Nitrogen (kg) from urea = bags × 46% N (standard urea analysis).
  static double nitrogenFromUrea(double ureaBags, {double kgPerBag = 50}) =>
      ureaBags * kgPerBag * 0.46;

  // ---------------- Diesel / irrigation ----------------

  /// Diesel cost for a job = hours × litres/hour × price per litre.
  static double dieselCost({
    required double hours,
    required double litresPerHour,
    required double pricePerLitre,
  }) =>
      hours * litresPerHour * pricePerLitre;

  /// Cost of one irrigation "turn" from a tube well = hours × diesel cost per
  /// hour (a 12 hp pump uses roughly 3 litres/hour).
  static double irrigationTurnCost({
    required double hours,
    double litresPerHour = 3,
    required double dieselPrice,
  }) =>
      dieselCost(
        hours: hours,
        litresPerHour: litresPerHour,
        pricePerLitre: dieselPrice,
      );

  // ---------------- Break-even ----------------

  /// Maund needed per acre to recover the cost:
  ///   break-even yield = total cost ÷ (area × price per maund).
  static double breakEvenMaundPerAcre({
    required double totalCost,
    required double areaAcres,
    required double pricePerMaund,
  }) {
    if (areaAcres <= 0 || pricePerMaund <= 0) return 0;
    return totalCost / (areaAcres * pricePerMaund);
  }

  /// Expected profit = (yield − break-even) × price × area.
  static double expectedProfit({
    required double yieldMaundPerAcre,
    required double breakEvenMaundPerAcre,
    required double pricePerMaund,
    required double areaAcres,
  }) =>
      (yieldMaundPerAcre - breakEvenMaundPerAcre) *
      pricePerMaund *
      areaAcres;

  // ---------------- Units ----------------

  /// Area from any unit (acre/kanal/marla/hectare) to acres.
  static double areaToAcres(double value, String unit) =>
      Units.toAcres(value, unit);

  /// Area in acres to any other unit.
  static double areaFromAcres(double acres, String unit) =>
      Units.fromAcres(acres, unit);

  /// Yield from kg or tons to maund.
  static double yieldToMaund(double value, String unit) =>
      Units.yieldToMaund(value, unit);

  // ---------------- Batai (share) ----------------

  /// Farmer's share of the produce in maund = total yield × share %.
  static double bataiShareMaund({
    required double totalYieldMaund,
    required double sharePercent,
  }) =>
      totalYieldMaund * sharePercent / 100;

  /// Value of the farmer's share = share (maund) × price per maund.
  static double bataiShareValue({
    required double totalYieldMaund,
    required double sharePercent,
    required double pricePerMaund,
  }) =>
      bataiShareMaund(
        totalYieldMaund: totalYieldMaund,
        sharePercent: sharePercent,
      ) *
      pricePerMaund;
}
