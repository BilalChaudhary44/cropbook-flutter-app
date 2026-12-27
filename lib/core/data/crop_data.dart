/// Crop library data — agronomy basics for the crops grown in Pakistan.
///
/// This is intentionally static, offline reference data (Module 2: "Crop
/// library/calendar"). Nothing is fetched from the internet.
class CropInfo {
  final String name;
  final String nameUr;
  final String season; // Rabi | Kharif | Zaid
  final String sowing;
  final String harvest;
  final int durationDays;
  final double seedRatePerAcre;
  final String seedRateUnit;
  final String fertilizer;
  final String pests;
  final double yieldMaundPerAcre; // expected, per acre
  final String note;

  const CropInfo({
    required this.name,
    required this.nameUr,
    required this.season,
    required this.sowing,
    required this.harvest,
    required this.durationDays,
    required this.seedRatePerAcre,
    required this.seedRateUnit,
    required this.fertilizer,
    required this.pests,
    required this.yieldMaundPerAcre,
    required this.note,
  });

  String localizedName(bool isUrdu) => isUrdu && nameUr.isNotEmpty ? nameUr : name;
}

class CropLibrary {
  static const List<String> seasons = ['Rabi', 'Kharif', 'Zaid'];

  static CropInfo? byName(String name) {
    for (final c in all) {
      if (c.name.toLowerCase() == name.toLowerCase()) return c;
    }
    return null;
  }

  static List<CropInfo> bySeason(String season) =>
      all.where((c) => c.season == season).toList();

  static const List<CropInfo> all = [
    CropInfo(
      name: 'Wheat',
      nameUr: 'گندم',
      season: 'Rabi',
      sowing: 'Nov – Dec',
      harvest: 'Apr – May',
      durationDays: 140,
      seedRatePerAcre: 50,
      seedRateUnit: 'kg',
      fertilizer: '2 bags DAP at sowing; 2 bags urea in two splits '
          '(tillering and booting).',
      pests: 'Rust, aphid, weeds (Phalaris minor).',
      yieldMaundPerAcre: 40,
      note: 'Irrigate at crown-root, tillering, booting, flowering and '
          'grain-fill stages (5–6 irrigations).',
    ),
    CropInfo(
      name: 'Rice',
      nameUr: 'چاول',
      season: 'Kharif',
      sowing: 'May – Jun',
      harvest: 'Oct – Nov',
      durationDays: 120,
      seedRatePerAcre: 8,
      seedRateUnit: 'kg',
      fertilizer: '1.5 bags DAP at transplanting; 2 bags urea in splits.',
      pests: 'Stem borer, leaf folder, blast, weeds.',
      yieldMaundPerAcre: 55,
      note: 'Keep a shallow water layer during tillering; drain before '
          'harvest.',
    ),
    CropInfo(
      name: 'Cotton',
      nameUr: 'کپاس',
      season: 'Kharif',
      sowing: 'Apr – May',
      harvest: 'Sep – Dec',
      durationDays: 180,
      seedRatePerAcre: 8,
      seedRateUnit: 'kg',
      fertilizer: '2 bags DAP at sowing; urea in 3 splits; potash on '
          'sandy soil.',
      pests: 'Whitefly, pink bollworm, jassid, thrips.',
      yieldMaundPerAcre: 25,
      note: 'Scout weekly for sucking pests; do not over-irrigate early.',
    ),
    CropInfo(
      name: 'Maize',
      nameUr: 'مکئی',
      season: 'Kharif',
      sowing: 'Jun – Jul',
      harvest: 'Sep – Oct',
      durationDays: 100,
      seedRatePerAcre: 12,
      seedRateUnit: 'kg',
      fertilizer: '2 bags DAP at sowing; 3 bags urea in three splits.',
      pests: 'Stem borer, shoot fly, fall armyworm.',
      yieldMaundPerAcre: 45,
      note: 'Most sensitive to water stress at tasseling and silking.',
    ),
    CropInfo(
      name: 'Sugarcane',
      nameUr: 'گنا',
      season: 'Kharif',
      sowing: 'Feb – Mar',
      harvest: 'Nov – Mar',
      durationDays: 330,
      // ~30,000 two-bud setts per acre (or 8–10 maunds / 320–400 kg seed cane).
      seedRatePerAcre: 30000,
      seedRateUnit: 'setts',
      fertilizer: '3 bags DAP and 2 bags SOP at planting; urea in splits.',
      pests: 'Borers, top borer, termites.',
      yieldMaundPerAcre: 800,
      note: 'Ratoon crop needs early nitrogen and gap filling.',
    ),
    CropInfo(
      name: 'Potato',
      nameUr: 'آلو',
      season: 'Rabi',
      sowing: 'Oct – Nov',
      harvest: 'Jan – Feb',
      durationDays: 100,
      seedRatePerAcre: 800,
      seedRateUnit: 'kg',
      fertilizer: '3 bags DAP; 2 bags urea; 2 bags SOP; add FYM.',
      pests: 'Late blight, aphid, cutworm.',
      yieldMaundPerAcre: 200,
      note: 'Earth-up at 25–30 days; avoid water stress at tuber bulking.',
    ),
    CropInfo(
      name: 'Sunflower',
      nameUr: 'سورج مکھی',
      season: 'Kharif',
      sowing: 'Jul – Aug',
      harvest: 'Oct – Nov',
      durationDays: 100,
      seedRatePerAcre: 3,
      seedRateUnit: 'kg',
      fertilizer: '1 bag DAP and 1 bag SOP; urea 1 bag in split.',
      pests: 'Head borer, aphid, bird damage.',
      yieldMaundPerAcre: 20,
      note: 'Keep bird scarers ready when the head starts filling.',
    ),
    CropInfo(
      name: 'Barley',
      nameUr: 'جو',
      season: 'Rabi',
      sowing: 'Nov – Dec',
      harvest: 'Apr – May',
      durationDays: 130,
      seedRatePerAcre: 40,
      seedRateUnit: 'kg',
      fertilizer: '1.5 bags DAP; 1.5 bags urea in split.',
      pests: 'Rust, aphid, weeds.',
      yieldMaundPerAcre: 30,
      note: 'More salt-tolerant than wheat — good for problem soils.',
    ),
    CropInfo(
      name: 'Sesame',
      nameUr: 'تل',
      season: 'Kharif',
      sowing: 'Jun – Jul',
      harvest: 'Sep – Oct',
      durationDays: 95,
      seedRatePerAcre: 1.5,
      seedRateUnit: 'kg',
      fertilizer: '1 bag DAP at sowing; light urea at flowering.',
      pests: 'Leaf roller, aphid, capsule borer.',
      yieldMaundPerAcre: 8,
      note: 'Avoid heavy irrigation; sesame hates water-logging.',
    ),
    CropInfo(
      name: 'Mustard',
      nameUr: 'سرسوں',
      season: 'Rabi',
      sowing: 'Oct – Nov',
      harvest: 'Mar – Apr',
      durationDays: 120,
      seedRatePerAcre: 2,
      seedRateUnit: 'kg',
      fertilizer: '1 bag DAP; 1 bag urea in split.',
      pests: 'Aphid, painted bug, alternaria blight.',
      yieldMaundPerAcre: 12,
      note: 'Watch for aphid in the flowering stage — spray if needed.',
    ),
    CropInfo(
      name: 'Gram',
      nameUr: 'چنا',
      season: 'Rabi',
      sowing: 'Oct – Nov',
      harvest: 'Mar – Apr',
      durationDays: 130,
      seedRatePerAcre: 15,
      seedRateUnit: 'kg',
      fertilizer: '1 bag DAP at sowing; legume fixes its own nitrogen.',
      pests: 'Pod borer (helicoverpa), blight.',
      yieldMaundPerAcre: 15,
      note: 'Seed treatment with fungicide prevents wilt and blight.',
    ),
    CropInfo(
      name: 'Mung bean',
      nameUr: 'مونگ',
      season: 'Kharif',
      sowing: 'Jun – Jul',
      harvest: 'Sep',
      durationDays: 75,
      seedRatePerAcre: 8,
      seedRateUnit: 'kg',
      fertilizer: '1 bag DAP at sowing; add rhizobium seed treatment.',
      pests: 'Whitefly, jassid, yellow mosaic.',
      yieldMaundPerAcre: 8,
      note: 'A short, soil-building crop — good before wheat.',
    ),
    CropInfo(
      name: 'Onion',
      nameUr: 'پیاز',
      season: 'Rabi',
      sowing: 'Oct – Dec',
      harvest: 'Apr – May',
      durationDays: 150,
      seedRatePerAcre: 4,
      seedRateUnit: 'kg',
      fertilizer: '2 bags DAP; 2 bags urea; 1 bag SOP.',
      pests: 'Thrips, purple blotch, onion fly.',
      yieldMaundPerAcre: 120,
      note: 'Stop irrigation 2–3 weeks before harvest for better storage.',
    ),
    CropInfo(
      name: 'Tomato',
      nameUr: 'ٹماٹر',
      season: 'Kharif',
      sowing: 'Feb – Mar / Jul – Aug',
      harvest: 'Jun – Jul / Nov',
      durationDays: 120,
      seedRatePerAcre: 0.15,
      seedRateUnit: 'kg',
      fertilizer: '2 bags DAP; 2 bags urea; 2 bags SOP; calcium sprays.',
      pests: 'Whitefly, fruit borer, late blight, leaf curl virus.',
      yieldMaundPerAcre: 250,
      note: 'Stake plants and prune suckers for a cleaner, bigger crop.',
    ),
  ];
}
