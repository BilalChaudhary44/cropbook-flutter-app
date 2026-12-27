# CropBook — Smart Farm Management App

CropBook is a **free, offline-first** farm management app for farmers in
Pakistan. It keeps field, crop, cost and sale records in one place and shows
the farmer their **real profit in Rupees** — using **acres, kanal, marla,
maund per acre and PKR** with the units farmers actually use.

Built with **Flutter** (Material 3), it runs on Android and iOS from one
codebase, supports **English and Urdu (with right-to-left layout)**, light and
dark mode, and works **100% offline** with all data stored on the phone.

> Status: **Phase 11 of the upgrade plan is complete** (**market rates** — a
> daily mandi (wholesale) price board that downloads free **AMIS Punjab** data
> and caches it offline, with manual prices as a fallback).
> Phases 1–10 (core setup, localization, theme, dashboard, fields/crops,
> activities, reminders, tips, expenses/labour/stock/credit,
> Harvest/Sales/Reports with PDF + CSV, Weather, the AI Leaf Scan with a
> bundled PlantVillage model, the extra modules — machinery, pest diary, lease,
> calculators and search — onboarding and seasons, plus water turns and
> budgets) are done.
> See [CHANGELOG.md](CHANGELOG.md).

> New here? Read the **[Simple Guide (Easy English)](PROJECT_GUIDE.md)** — it
> explains the whole project in plain words you can share with anyone.

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/dashboard.jpg" width="220" alt="CropBook dashboard with season profit">
  <img src="docs/screenshots/fields.jpg" width="220" alt="My Fields list">
  <img src="docs/screenshots/field-detail.jpg" width="220" alt="Field detail and crop timeline">
  <img src="docs/screenshots/ai-leaf-scan.jpg" width="220" alt="AI Leaf Scan">
</p>
<p align="center">
  <img src="docs/screenshots/profit-loss.jpg" width="220" alt="Profit and loss report">
  <img src="docs/screenshots/urdu-dashboard.jpg" width="220" alt="Urdu right-to-left dashboard">
  <img src="docs/screenshots/more.jpg" width="220" alt="More tools and records">
</p>

## Features

| Module | What it does |
| --- | --- |
| 1. Farm Dashboard | Greeting, season profit/income/expense, weather card, 6-month income vs expense chart, tip of the day, quick stats (incl. total area), budget, quick actions, upcoming (next 7 days) tasks |
| 2. Fields & Crops | Full field CRUD (name, area, unit, soil, water, variety, season, dates, notes, **photo**, **map pin**), tabbed field detail (Overview · Activities · Expenses · Harvest · Notes), **offline crop library + crop calendar** |
| 3. Activities (Sowing / Fertilizer / Irrigation) | Record every activity with cost; **unified activities timeline** with type filters and season spend; costs flow into Expenses automatically |
| 4. Expenses & Finance | Categories, budget, charts, profit tracking; **Labour register**, **Stock / inventory** and **Credit (udhaar) ledger**, all feeding one money model |
| 5. Harvest & Sales | Harvest records with **yield per acre vs last season/average**, sales list with **partial payments** (received/remaining), buyers |
| 6. Reports | Profit/loss per crop & field, monthly chart, **Season/Year/Custom** filters, **PDF + CSV export** |
| 7. Weather | Free Open-Meteo weather that follows the **device's GPS location** (with saved/profile fallback), with **hourly strip, UV index, farm advisory, 7-day forecast with range bars** and a **10-minute offline cache**; rule-based field alerts and a rain reminder |
| 8. AI Leaf Scan | On-device leaf disease detection — bundled **PlantVillage model** (38 classes, 14 crops) with an offline colour-engine fallback, **confidence + severity**, bilingual advice, scan history |
| 9. Tips & Yield | Offline crop guide + **farm tips (English & Urdu)** with category filters |
| 10. Reminders / Notifications | **Scheduled local reminders** for irrigation, fertilizer, spray, harvest & payments, with unread tracking |
| 11. Settings & Extras | Profile, language, theme, units, backup/restore, PIN lock, demo data, **current season** |
| 12. Machinery & Fuel | Machine/implement register with a **fuel log** (litres × rate, running hours), running-cost totals |
| 13. Pest Diary | Pest/disease sightings with **severity, action taken, product and cost** |
| 14. Land Lease / Batai | Lease & **batai (share)** agreements with rent, **payments and outstanding**, plus a **photo of the agreement** |
| 15. Farm Calculators | Offline **seed, fertilizer, diesel/irrigation, break-even, batai share** calculators and a **unit converter** |
| 16. Search | **Global search** across fields, sales, expenses, labour, stock, machinery, pests, leases and reminders |
| 17. Seasons & Onboarding | **Rabi/Kharif/Zaid** seasons with a current selection that drives the dashboard and reports, plus a localized **onboarding tour** |
| 18. Water Turns | Warabandi-style water-turn planner — field, source, date, time and hours — with a **next 7 days** view and Scheduled/Done/Missed status |
| 19. Budgets | **Monthly per-category budgets** with spent/left progress bars and an **over-budget alert** |
| 20. Market Rates | Daily **mandi (wholesale) prices** from free **AMIS Punjab** data for 68 Punjab mandis, **cached offline**, searchable by crop, with **manual prices** for anything the board misses |

Bottom navigation: **Home · Fields · Finance · Weather · More**.

---

## Tech stack (all packages are free — no paid keys, no credit card)

| Package | Purpose | Free? |
| --- | --- | --- |
| `flutter` / `flutter_localizations` | App framework + localization (English/Urdu, RTL) | ✅ |
| `cupertino_icons` | Icons | ✅ |
| `go_router` | Navigation / routing | ✅ |
| `shared_preferences` | Local offline storage (JSON) | ✅ |
| `intl` | Date & number formatting | ✅ |
| `path_provider` | Local file storage (backups, photos) | ✅ |
| `image_picker` | Pick/take photos | ✅ |
| `http` | Weather requests | ✅ |
| `geolocator`, `geocoding` | Farm GPS location + place names | ✅ |
| `fl_chart` | Charts (donut, bar, line) | ✅ |
| `flutter_map`, `latlong2` | Optional free OpenStreetMap field map (no key) | ✅ |
| `flutter_local_notifications`, `timezone` | Local reminders & alerts | ✅ |
| `pdf`, `printing` | Offline PDF report build + in-app preview/print/share | ✅ |
| `tflite_flutter`, `image` | On-device leaf analysis (bundled PlantVillage model + offline colour engine) | ✅ |

Free services: **Open-Meteo** weather API (no key) and **OpenStreetMap** tiles
for the optional field map (no key).

> **AI Leaf Scan model:** the app ships a free **PlantVillage** TFLite model
> (38 classes across apple, blueberry, cherry, corn/maize, grape, orange, peach,
> bell pepper, potato, raspberry, soybean, squash, strawberry and tomato). It
> runs fully on-device. Crops outside this list (e.g. wheat, rice, cotton,
> sugarcane, mango) are not recognised reliably, and every result is shown as a
> guide to confirm with an agriculture officer. To swap in a newer model, drop a
> `plant_disease_model.tflite` (224×224×3, [-1,1] input) and a matching
> `plant_labels.txt` into `assets/models/`.

---

## Getting started

```bash
# 1. Install dependencies
flutter pub get

# 2. Run on a connected device or emulator
flutter run

# 3. Checks
flutter analyze
flutter test
```

Requires Flutter 3.32+ (Dart 3.8+). Null safety is enabled everywhere.

---

## Building a release APK

```bash
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
```

For a smaller, split-per-ABI build:

```bash
flutter build apk --release --split-per-abi
```

To install directly on a phone:

```bash
flutter install --release
```

---

## Folder structure

```
cropbook/
├── lib/
│   ├── main.dart                  # app entry: settings, localization, theme
│   ├── app/
│   │   ├── app_theme.dart         # light + dark themes, colours
│   │   ├── app_settings.dart      # runtime language/theme/PIN controller
│   │   ├── main_shell.dart        # shared page scaffold
│   │   └── router.dart            # all routes (go_router)
│   ├── core/
│   │   ├── database/              # local_database.dart (versioning, backup)
│   │   ├── data/                  # crop_data.dart, tips.dart (offline content)
│   │   ├── localization/          # app_strings.dart (English + Urdu)
│   │   ├── utils/                 # stores + helpers (units, currency, dates, photos, reminders)
│   │   └── widgets/               # shared widgets (nav, tiles, chart, map, buttons)
│   └── features/
│       ├── auth/                  # splash, onboarding, login, signup, PIN
│       ├── dashboard/
│       ├── fields/
│       ├── crops/                 # crop library, crop detail, crop calendar
│       ├── activities/            # unified sowing/fertilizer/irrigation timeline
│       ├── records/               # sowing, fertilizer, irrigation
│       ├── reminders/             # reminders / notifications
│       ├── tips/                  # farm tips (English & Urdu)
│       ├── expenses/
│       ├── labour/                # hired-labour register
│       ├── stock/                 # inventory + movements
│       ├── credit/                # udhaar ledger (I owe / owed to me)
│       ├── harvest_sales/
│       ├── reports/
│       ├── weather/
│       ├── settings/              # settings + about
│       ├── leaf_scan/             # AI leaf analysis (offline engine + history)
│       ├── machinery/             # machine register + fuel log
│       ├── pests/                 # pest diary
│       ├── lease/                 # land lease & batai agreements
│       ├── calculators/           # offline farm calculators
│       └── search/                # global record search
├── assets/                        # images, icons, AI model
├── test/                          # unit + widget tests
├── CHANGELOG.md
├── PROJECT_GUIDE.md               # simple, easy-English guide to the app
└── pubspec.yaml
```

---

## Data & privacy

- Everything is stored **on the phone** in `shared_preferences` (JSON), keyed
  per user. No account server, no ads, no tracking.
- **Backup / Restore**: Settings → Data writes a JSON backup to the app's
  documents folder and can restore it later.
- The only online features are the **weather** (free Open-Meteo API) and the
  optional **field map tiles** (OpenStreetMap). Both need no key/account, and
  everything else — including your map pin coordinates — works offline.

---

## Localization

The app ships with **English** and **Urdu (اردو)**. Urdu automatically flips
the layout to right-to-left. Strings live in
`lib/core/localization/app_strings.dart`; add a key to both the `_en` and
`_ur` maps and use `AppStrings.of(context).t('your_key')`.

---

## Roadmap (phases)

1. ✅ Core setup: theme, navigation, localization, database, settings, demo data
2. ✅ Dashboard upgrades & Fields/Crops (CRUD, tabs, photos, map, crop library)
3. ✅ Activities timeline, reminders/notifications, farm tips
4. ✅ Expenses (extended), labour, stock, credit
5. ✅ Harvest, Sales (partial payments), Reports (PDF + CSV)
6. ✅ Weather: hourly strip, UV index, farm advisory, 7-day forecast, offline cache
7. ✅ AI Leaf Analysis: offline colour engine, confidence/severity, advice, history
8. ✅ Extra modules: machinery & fuel, pest diary, land lease/batai, farm calculators, global search
9. ✅ Onboarding & seasons
10. ✅ Water turns & monthly category budgets
11. 🚧 Remaining extras — ✅ Market rates (AMIS Punjab); crop storage & documents next
12. Polish, tests, release APK guide

---

## Firebase setup

Cloud sign-in and sync use Firebase Auth and Cloud Firestore. The real
`google-services.json` and `lib/firebase_options.dart` are gitignored for
security. To run the cloud features, create your own Firebase project, run
`flutterfire configure`, and place `google-services.json` in `android/app/`.
The app also works fully offline without an account.

## Author

**Bilal Ahmad** — BS Software Engineering, COMSATS University Islamabad,
Sahiwal Campus. GitHub: [BilalChaudhary44](https://github.com/BilalChaudhary44)

## License

For educational use (COMSATS University Islamabad, Sahiwal Campus project).
