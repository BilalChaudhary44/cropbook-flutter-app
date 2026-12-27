# Changelog

All notable changes to CropBook are listed here, phase by phase.
Format follows the project's own phase plan (see README).

---

## Phase 1 — Study, core setup, localization, theme & settings

### Study (Step Zero)
- Read `pubspec.yaml`, all of `lib/`, `assets/`, `test/` and the
  `CropBook_UI_Design_Document.docx` design document.
- Confirmed the existing architecture: **go_router** navigation +
  **SharedPreferences** JSON "Store" classes, custom green Material 3 theme.
- `flutter pub get` and `flutter analyze`: clean before changes.

### Decision (agreed with the maintainer)
- **Keep the existing architecture** (go_router + SharedPreferences stores)
  and extend it, instead of rewriting to Riverpod/Drift.
- Add **English + Urdu (RTL)** and **light/dark mode** in this phase.

### Created
- `lib/core/localization/app_strings.dart` — English/Urdu strings, RTL
  delegates, `AppStrings.of(context).t('key')`.
- `lib/core/utils/settings_store.dart` — persists language, theme, currency,
  area unit and PIN lock.
- `lib/app/app_settings.dart` — `AppSettingsController` (ChangeNotifier)
  that drives language/theme/PIN at runtime.
- `lib/features/settings/settings_screen.dart` — profile edit, language,
  theme, area unit, backup/restore, demo data, PIN lock, logout.
- `lib/features/settings/about_screen.dart` — Help & About.
- `lib/features/auth/pin_lock_screen.dart` — optional 4-digit app lock.
- `lib/core/utils/demo_data.dart` — load/delete sample farm data
  (records are tagged `demo: true`).
- `test/settings_test.dart` — tests for strings, currency, dates,
  validators, settings store, backup/restore and demo data.

### Filled from empty (were 0 bytes)
- `lib/app/main_shell.dart` — shared page scaffold with bottom navigation.
- `lib/core/database/local_database.dart` — schema version + `migrate()`,
  `exportAll`/`importAll`, `backupToFile`, `listBackups`, `restoreFromFile`.
- `lib/core/utils/currency_helper.dart` — Rupee formatting.
- `lib/core/utils/date_helpers.dart` — stored date format helpers.
- `lib/core/utils/validators.dart` — reusable form validators.
- `lib/core/widgets/app_text_field.dart` — shared text field.
- `lib/core/widgets/primary_button.dart` — shared primary button.
- `lib/features/auth/auth_service.dart` — login/register/logout + PIN wrapper.

### Edited
- `pubspec.yaml` — added `flutter_localizations`, bumped `intl` to `^0.20.2`.
- `lib/app/app_theme.dart` — added a full **dark theme** and shared
  navigation-bar styling; kept all existing colours.
- `lib/main.dart` — load settings, run DB migration, apply locale /
  localizations / theme mode, and show the PIN lock when enabled.
- `lib/app/router.dart` — added `/settings` and `/about` routes.
- `lib/core/widgets/app_bottom_nav.dart` — localized tab labels.
- `lib/features/profile/profile_screen.dart` — replaced all "coming soon"
  stubs with real navigation (Settings, About, Weather alerts) and localized
  the menu.
- `lib/features/dashboard/dashboard_screen.dart` — localized greeting,
  section titles, quick actions and task text; added today's date.
- `lib/core/utils/units.dart` — added **marla** to area conversions.

### Verification
- `flutter pub get` ✅
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **37 tests passed** ✅

### Notes / next
- Localization covers the shell (bottom nav), dashboard, settings, about and
  profile in Phase 1. Remaining screens keep English text and will be
  translated in later phases using the same `AppStrings` keys.
- Dark mode is wired at the app/theme level; per-screen dark polish continues
  in later phases.
- Next: **Phase 2 — Dashboard & Fields/Crops**.

---

## Phase 2 — Farm dashboard & Fields/Crops

### Dashboard (Module 1)
- Added a **weather card** (offline-safe: shows cached/last weather, falls back
  to "Weather offline — tap to open" when there is no network or location).
- Added **Tip of the Day** from a new offline tips library.
- Added a **6-month income vs expense chart** on the dashboard.
- Added **total area** (in acres, unit-aware) to the overview tiles.
- Reworked **Upcoming (next 7 days)** to show real expected-harvest dates from
  the farmer's own fields, plus fields flagged "Harvest soon".
- Quick actions now match the spec: **Add expense · Activity · Harvest · Field**
  (Activity opens a bottom sheet for sowing/fertilizer/irrigation).

### Fields & Crops (Module 2)
- **Full field CRUD**: edit an existing field, in addition to add/delete.
  `FieldStore` gained `updateField`, `getField`, and optional extra attributes
  (backward compatible, so existing callers and data keep working).
- New field attributes: **variety, season (Rabi/Kharif/Zaid), sowing date,
  expected harvest date, notes and a photo**; the expected-harvest date is
  auto-suggested from the crop's typical duration.
- **Optional free map** (flutter_map + OpenStreetMap, no API key): tap to pin a
  field's coordinates; the field detail page shows the pinned map.
- **Field detail tabs**: Overview · Activities · Expenses · Harvest · Notes.
  Each tab uses real records and supports deleting a record.
- **Field photos** are copied into the app's documents folder so they persist
  (new `PhotoStore`), and shown as thumbnails in the field list.
- **Offline crop library** (`crop_data.dart`, 14 common Pakistani crops) with a
  searchable list, a detail page (season, windows, duration, seed rate,
  expected yield, fertilizer, pests), and a **crop calendar** that shows what is
  typically sown/harvested each month plus the farmer's own field schedule.

### Created
- `lib/core/data/tips.dart` — offline farming tips (Tip of the Day).
- `lib/core/data/crop_data.dart` — `CropLibrary` with 14 crops (EN + UR names).
- `lib/core/utils/photo_store.dart` — pick + persist + delete app photos.
- `lib/core/widgets/income_expense_chart.dart` — shared bar chart.
- `lib/core/widgets/location_map.dart` — OpenStreetMap view + tap-to-pick.
- `lib/features/crops/crop_library_screen.dart`
- `lib/features/crops/crop_detail_screen.dart`
- `lib/features/crops/crop_calendar_screen.dart`
- `test/phase2_test.dart`, `test/phase2_widget_test.dart`

### Edited
- `pubspec.yaml` — added `flutter_map` and `latlong2` (free, no API key).
- `lib/core/utils/field_store.dart` — extra fields, `getField`, `updateField`.
- `lib/features/fields/add_field_screen.dart` — now add **and** edit.
- `lib/features/fields/field_details_screen.dart` — tabbed detail page.
- `lib/features/fields/fields_screen.dart` — localized, crop-library action,
  photo thumbnails.
- `lib/features/dashboard/dashboard_screen.dart` — weather, tip, chart,
  total area, real upcoming tasks, spec quick actions.
- `lib/features/reports/reports_screen.dart` — reuses the shared chart widget.
- `lib/features/profile/profile_screen.dart` — Crop library menu entry.
- `lib/app/router.dart` — `/fields/edit/:id`, `/crops`, `/crops/calendar`,
  `/crops/:name`.
- `lib/core/localization/app_strings.dart` — ~70 new EN/UR keys.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **46 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

### Notes / next
- The map is optional and online for tiles (OpenStreetMap); coordinates are
  stored offline and the map re-fills when back online.
- Crop library content is English agronomy text (crop names are shown in Urdu
  too); translating the agronomy notes is tracked for the polish phase.
- Next: **Phase 3 — Activities, reminders & Tips**.

---

## Phase 3 — Activities, reminders & Tips

### Activities (Module 3)
- New **Farm activities** screen (`/activities`): one timeline of every
  **sowing, fertilizer and irrigation** record across all fields, with
  type filter chips (All / Sowing / Fertilizer / Irrigation), a season-spend
  summary, per-record cost, delete, and a quick-add sheet.
- Sowing, fertilizer and irrigation records already feed the Expenses module
  through `ExpenseStore.totalExpense()` (each cost counted once); this phase
  surfaces them together without double-counting.
- Reachable from the dashboard ("Farm activities" row) and the More menu.

### Reminders (Notifications)
- New **Reminders** screen (`/reminders`) following the design doc's
  Notifications page: upcoming and past sections, **unread items highlighted**
  with a green background and dot, mark-one/mark-all read, done toggle and
  delete. Unread count shows as a badge on the dashboard bell.
- New **Add reminder** form (`/reminders/add`): title, type (irrigation,
  fertilizer, spray, harvest, payment, other), optional field, date, time and
  note.
- Real **scheduled local notifications**: new `ReminderStore` (per-user JSON)
  and `ReminderScheduler` re-arm reminders at app start; `NotificationService`
  now initializes the `timezone` database (Asia/Karachi) and supports
  `schedule`/`cancel`/`cancelAll` using inexact alarms (no special Android
  permission needed).
- Android manifest updated with the scheduled-notification receivers and the
  notification/boot permissions.
- The 7-day forecast rain card now has a **"Set rain reminder"** button that
  opens the reminder form pre-filled.

### Tips (Module 9, first pass)
- New **Farm tips** screen (`/tips`): today's tip plus a filterable list
  (Irrigation / Fertilizer / Pests / Soil / General).
- The tips library grew from 12 to **18 tips**, each now with **English and
  Urdu** text, and category helpers (`Tips.byCategory`).
- Dashboard tip card is tappable and now shows the **Urdu** tip when the app
  language is Urdu.

### Created
- `lib/core/utils/reminder_store.dart` — `Reminder` model + per-user CRUD,
  unread counts and upcoming/sorted views.
- `lib/core/utils/reminder_scheduler.dart` — schedules reminders through the
  notification plugin (best-effort, never loses data).
- `lib/features/activities/activities_screen.dart`
- `lib/features/reminders/reminders_screen.dart`
- `lib/features/reminders/add_reminder_screen.dart`
- `lib/features/tips/tips_screen.dart`
- `test/phase3_test.dart`, `test/phase3_widget_test.dart`

### Edited
- `lib/core/utils/notification_service.dart` — timezone init + scheduled
  notifications, unified "Farm reminders" channel.
- `lib/core/data/tips.dart` — Urdu text, 6 more tips, categories, helpers.
- `lib/app/router.dart` — `/activities`, `/reminders`, `/reminders/add`,
  `/tips`.
- `lib/core/localization/app_strings.dart` — ~70 new EN/UR keys.
- `lib/features/dashboard/dashboard_screen.dart` — bell opens reminders with an
  unread badge, "Farm activities" row, tappable localised tip card.
- `lib/features/profile/profile_screen.dart` — Activities, Reminders and Tips
  menu entries.
- `lib/features/weather/forecast_screen.dart` — "Set rain reminder" button.
- `lib/main.dart` — re-arm reminders at startup.
- `android/app/src/main/AndroidManifest.xml` — scheduled-notification
  receivers + permissions.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **61 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

### Notes / next
- Reminders use inexact alarms (no `SCHEDULE_EXACT_ALARM` permission), which is
  accurate enough for farm tasks and keeps the app free of extra permissions.

---

## Phase 3.5 — Dark-mode readability fix

### Fixed
- Text was invisible in **dark mode** until tapped/selected on many screens.
  Cause: screens hardcoded light-palette text colours (`AppTheme.ink`,
  `Colors.black54/45/38/26/87`), chip/button fills and `AppTheme.background`
  as the scaffold colour, which clashed with the dark theme surfaces.
- Added theme-aware helpers to `app_theme.dart` — `textPrimary`,
  `textSecondary`, `textHint`, `surface`, `cardBorder`, `softAccent`,
  `onSoftAccent`, `isDark` — and switched every screen to them.
- Replaced all `AppTheme.lightGreen` accent fills with
  `AppTheme.softAccent(context, AppTheme.lightGreen)`, all `AppTheme.background`
  scaffold colours with `Theme.of(context).scaffoldBackgroundColor`, and
  hardcoded `Colors.white` selection/card fills with `Theme.of(context).cardColor`
  (fixes invisible selected tiles in Add Expense, Irrigation and Field Details).
- Gave the custom bar/line chart painters explicit label colours (no `context`).
- Fixed a lowercased `indicatorColor` in the bottom navigation.

### Also fixed
- `ReminderStore` used `microsecondsSinceEpoch` as the record id; the Windows
  clock can repeat within a tick, so two reminders shared an id and
  `toggleDone` flipped the wrong one. Ids are now `'<timestamp>-<seq>'`.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **61 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

---

## Phase 4 — Expenses, labour, stock & credit

### Expenses (Module 4) — extended
- The existing Expenses screen, money model and Add-expense form are kept and
  now **also draw from the new Labour and Credit modules**.
- Added a **finance-tools bar** on the Expenses screen linking to Labour,
  Stock and Credit.

### Labour (Module 4a)
- New **Labour** register (`/labour` + `/labour/add`): worker/group, work type
  (Sowing, Weeding, Spraying, Fertilizer, Harvest, Irrigation, Other), optional
  field, date, days × daily wage, paid toggle and note.
- Summary cards show **total labour cost** and **owed to workers**; you can mark
  a record paid/unpaid and delete with a long press.
- Cost is `days × rate` and is counted **once** by `ExpenseStore.totalExpense()`.

### Stock / inventory (Module 4b)
- New **Stock** screen (`/stock`, `/stock/add`, `/stock/edit/:id`): items with
  category (Seed, Fertilizer, Pesticide, Tool, Produce, Other), quantity, unit
  (kg, bag, litre, maund, piece), re-order level and cost per unit.
- Summary shows **total stock value** and how many items are **running low**.
- **Stock in / Stock out** quick buttons adjust the quantity (never below zero)
  and keep a movement history; deleting an item removes its moves too.

### Credit / udhaar (Module 4c)
- New **Credit** ledger (`/credit` + `/credit/add`) with two tabs: **I owe**
  (payable) and **Owed to me** (receivable), each with person, phone, amount,
  already-paid, remaining, dates and optional field.
- **Add payment** (capped at the total) and **Mark settled** per entry, with a
  progress bar and outstanding amount.

### Money model (documented in the stores)
- `ExpenseStore.totalExpense()` = manual (non-dedicated) + sowing + fertilizer
  + irrigation + harvest labour + **hired labour** + **full credit payables**.
- `ExpenseStore.totalIncome()` = realized (Paid) sales + **the received part of
  credit receivables**. Outstanding receivables stay as receivables.
- `AnalyticsStore` (per-crop profit, monthly totals, crop analytics) and the
  Field Details "spent so far" now include labour and credit payable too.
- The Credit ledger is a **separate** record from Sales/Expenses to avoid users
  double-entering the same money.

### Created
- `lib/core/utils/labour_store.dart`
- `lib/core/utils/stock_store.dart`
- `lib/core/utils/credit_store.dart`
- `lib/features/labour/labour_screen.dart`, `.../add_labour_screen.dart`
- `lib/features/stock/stock_screen.dart`, `.../add_stock_screen.dart`
- `lib/features/credit/credit_screen.dart`, `.../add_credit_screen.dart`
- `test/phase4_test.dart`, `test/phase4_widget_test.dart`

### Edited
- `lib/core/utils/expense_store.dart` — labour + credit in income/expense.
- `lib/core/utils/analytics_store.dart` — labour + credit per crop and monthly.
- `lib/features/fields/field_details_screen.dart` — field labour in spend.
- `lib/features/expenses/expenses_screen.dart` — finance-tools bar.
- `lib/features/profile/profile_screen.dart` — Labour, Stock and Credit entries.
- `lib/core/utils/demo_data.dart` — demo labour, stock and credit records.
- `lib/app/router.dart` — `/labour`, `/labour/add`, `/stock`, `/stock/add`,
  `/stock/edit/:id`, `/credit`, `/credit/add`.
- `lib/core/localization/app_strings.dart` — ~110 new EN/UR keys.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **80 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

### Notes / next
- Labour and credit records also fix the sorting of stored dates by parsing them
  (`dd MMM yyyy`) instead of comparing strings.
- Next: **Phase 5 — Harvest & Sales/reports** polish and the remaining modules.

---

## Phase 5 — Harvest, Sales & Reports (upgrade + PDF/CSV export)

### Harvest records (Module 5)
- New **Harvest records** list (`/harvests`) showing every harvest with crop,
  field, total yield, yield per acre and labour cost; delete from the menu.
- The **Add harvest** form now shows the **yield per acre** and compares it with
  **last season** and your **average** (both in Maund/acre) using the real yield
  history for the chosen crop.

### Sales (Module 5)
- Sales list is fully localised and shows a **"Still to receive"** amount plus
  the number of pending payments at the top.
- Each sale card shows the **remaining** amount for Partial/Pending sales and a
  menu to **Add payment**, **Mark paid** or **Delete**.
- **Add sale** now records an **amount received** for Partial sales and reuses
  the live net-amount calculation (gross − commission = net).
- A quick **Harvest records** button was added to the Sales app bar; Sales and
  Harvests are also linked from the Profile menu.

### Reports (Module 6)
- **Profit & Loss** screen is localised and gains **Season / This year / Custom**
  filter chips (Custom opens a date-range picker); the chart and per-crop list
  follow the selected period.
- **Export PDF** builds the full P&L report offline (`pdf` + `printing`) and
  opens the in-app preview with print/share options.
- **Export CSV** writes the same report to a `.csv` file in the app documents
  folder and reports the saved path.
- Crop analytics is localised and accepts a deep-link crop
  (`/reports/crop/:id`).

### Money model
- Sales now carry an `amountReceived` field. `ExpenseStore.totalIncome()` counts
  the **received part of Partial sales** (plus Paid sales and received credit);
  the unpaid remainder stays a receivable (`receivableIncome()`).
- `AnalyticsStore` (per-crop profit, monthly totals, crop analytics) counts the
  received part too.
- Added `AnalyticsStore.periodReport(from, to)` for the report date filters;
  with no range it returns the exact season-to-date totals.

### Created
- `lib/core/utils/report_exporter.dart` — offline PDF (via `pdf` + `printing`)
  and CSV report builder.
- `lib/features/harvest_sales/harvests_screen.dart`
- `test/phase5_test.dart`, `test/phase5_widget_test.dart`

### Edited
- `pubspec.yaml` — added `pdf` and `printing`.
- `lib/core/utils/sale_store.dart` — `receivedAmount`, `addPayment`, `markPaid`,
  `outstandingOf`, `pendingAmount`, date-sorted lists, collision-safe ids.
- `lib/core/utils/expense_store.dart` — received part of Partial sales in income.
- `lib/core/utils/analytics_store.dart` — received-part income, `periodReport`.
- `lib/features/harvest_sales/{sales_screen,add_sale_screen,add_harvest_screen}.dart`
  — localised + new fields/actions.
- `lib/features/reports/{reports_screen,crop_analytics_screen}.dart` — localised,
  filters, export, crop deep-link.
- `lib/features/profile/profile_screen.dart` — Harvest records entry.
- `lib/app/router.dart` — `/harvests`; `/reports/crop/:id` passes the crop.
- `lib/core/utils/demo_data.dart` — demo Partial sale with a received amount.
- `lib/core/localization/app_strings.dart` — ~120 new EN/UR keys.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **97 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

### Notes / next
- PDF/CSV labels are kept in English so printed files read the same on any
  device; on-screen text follows the selected language.
- Next: **Phase 6 — Weather**, then AI Leaf Scan and final polish.

---

## Phase 6 — Weather: hourly, offline cache & localization

### Weather today (Module 7)
- The screen is now fully localised (English/Urdu) and shows the current
  temperature, humidity, wind, rain and a **UV index** read from the hourly
  data, plus a rule-based **farm advisory** (spraying, irrigation, heat, sun).
- The **farm advisory is condition-based**: it reads the real wind, rain,
  temperature, humidity and UV and gives the matching advice — e.g. it blocks
  spraying when it is windy, raining or too hot, warns of **frost**, of
  **fungal disease** on warm humid days and of **strong sun** — and it always
  states the **exact rain chance for today** (the highest hourly probability)
  instead of a fixed sentence.
- A **horizontal hourly strip** (next ~12 hours) shows the icon, temperature
  and rain chance for each hour; "Now" marks the current hour.

### 7-day forecast
- Localised with day names, rain chance, **high/low temperature range bars**
  (drawn with a custom painter) and a week high/low legend.
- A **rain alert** card names the first wet day and offers a one-tap
  **Set rain reminder**; otherwise a **dry-spell** card is shown.

### Alerts
- The alerts screen is localised and the alert engine now returns data objects
  (`WeatherAlert`) that are translated at render time (`alert_*` keys) instead
  of baked-in English sentences; notifications use the current app language.

### Offline-first cache
- `WeatherStore` caches the current + hourly weather and the 7-day forecast in
  `shared_preferences` (JSON) with a **10-minute freshness window**
  (`isFresh`) and `clearCache`.
- Both weather screens paint the cached data immediately and only hit the
  network when the cache is stale; when the fetch fails they keep showing the
  saved numbers with an **"offline — updated at hh:mm" banner**.

### Money/model
- No money-model changes; weather is read-only and works fully offline after
  the first successful fetch.

### Created
- `test/phase6_test.dart` — hourly parsing, `hourAt`, UV bands, WMO code keys,
  the condition-based advisory rules, the offline cache round-trip, TTL
  freshness and the new localization keys.

### Edited
- `lib/core/utils/weather_service.dart` — `hourly()` + `parseHourly()`,
  `hourAt()`, `uvCategory()`, `codeKey()`, and the `advice()` rules engine
  (`WeatherAdvice`).
- `lib/core/utils/weather_store.dart` — cached current/hourly + forecast,
  `isFresh`, `clearCache`.
- `lib/features/weather/{weather_screen,forecast_screen,alerts_screen}.dart`
  — localised, hourly strip, UV, advisory, forecast range bars, offline banner.
- `lib/core/utils/weather_alert_service.dart` — alert types as translation
  keys and a localised notification body.
- `lib/core/localization/app_strings.dart` — ~70 new EN/UR weather keys.
- `test/phase3_widget_test.dart` — made the tips test date-independent (the
  featured "today's tip" can also match the list entry).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **121 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

### Notes / next
- The weather screens keep working offline once data has been fetched; a fetch
  is skipped entirely while the cache is under 10 minutes old.
- `WeatherService.codeKey` maps every code ≥ 95 (including unknown ones) to
  `w_thunder`; the `w_weather` string is a defensive fallback only.
- Next: **Phase 7 — AI Leaf Analysis**, then final polish.

---

## Phase 7 — AI Leaf Analysis (on-device leaf disease detection)

### Leaf scan (Module 8)
- New **AI Leaf Scan** home (`/leaf-scan`): take a photo or choose one from the
  gallery, then the app analyses it **on the phone** (no internet). A hero card
  explains the feature, quick-stat tiles show total vs problem scans, and the
  three most recent results are listed with thumbnails.
- New **Scan result** page (`/leaf-scan/result`): shows the photo, the disease
  name, a **confidence bar**, a **severity** chip (Healthy / Low / Moderate /
  High), a plain-language **"What it is"** description and an actionable
  **"What to do"** treatment list. From here you can **save to history**, pick
  the **field** the leaf came from, add a note, **share the result** and set a
  one-tap **spray reminder**.
- New **Scan history** (`/leaf-scan/history`): every past scan newest-first
  with thumbnail, disease, confidence, severity, field and date; tap to reopen
  the full result, long-press to delete the scan **and its saved photo**.

### On-device analysis engine
- New `LeafAnalyzer` (pure Dart, fully offline): decodes the photo with the
  `image` package, downsamples it and buckets every pixel into
  healthy/chlorotic (yellow)/necrotic (brown)/rust (orange)/powdery (white)/
  dark groups, then maps the dominant pattern to a likely problem — **healthy,
  leaf spot, blight, rust, powdery mildew, nutrient deficiency, pest damage or
  "could not read"** — with a confidence score and a severity from the affected
  area. Very dark or unreadable photos return the "could not read" guide.
- New `LeafDiseases` catalog: bilingual (English + Urdu) name, description and
  treatment steps for every condition the engine can report.
- **Optional TFLite model hook**: `TfliteLeafModel` will use a bundled model at
  `assets/models/leaf_disease.tflite` (224×224 RGB, one score per label) when
  present and fall back to the colour engine otherwise, so a trained model can
  be dropped in later without touching the screens. The `tflite_flutter` and
  `image` packages already listed in the stack are now wired to the module.

### Scan storage
- New `ScanStore` (per-user JSON): saves image path, disease, confidence,
  severity, field, note and date; supports add/update/delete, get-by-id, a
  newest-first sort and a "problem scans" count. Photos reuse the existing
  `PhotoStore` so they persist and are cleaned up when a scan is deleted.

### Wiring
- Routes `/leaf-scan`, `/leaf-scan/result` and `/leaf-scan/history` (the result
  route accepts a fresh photo path **or** a saved `ScanRecord`).
- Entry points: a **dashboard** row ("AI Leaf Scan") under Farm activities and
  a **Profile → AI Leaf Scan** menu item.

### Created
- `lib/core/utils/leaf_analyzer.dart` — `LeafDiagnosis` + offline colour engine
  and the pluggable `LeafModelRunner` seam.
- `lib/core/utils/leaf_model.dart` — optional TFLite classifier loader.
- `lib/core/utils/scan_store.dart` — `ScanRecord` + per-user `ScanStore`.
- `lib/core/data/leaf_diseases.dart` — bilingual disease catalog.
- `lib/features/leaf_scan/{leaf_scan_screen,scan_result_screen,scan_history_screen}.dart`
  (replacing three placeholder files that were leftover copies of the Sales
  screen).
- `test/phase7_test.dart`, `test/phase7_widget_test.dart`.

### Edited
- `lib/app/router.dart` — the three leaf-scan routes; result route handles both
  a photo path and a saved record.
- `lib/features/profile/profile_screen.dart` — AI Leaf Scan menu entry.
- `lib/features/dashboard/dashboard_screen.dart` — AI Leaf Scan row.
- `lib/core/localization/app_strings.dart` — ~45 new EN/UR keys.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **151 tests passed** ✅
- `flutter build apk --debug` → **built successfully** ✅

### Notes / next
- The shipped analyser is a transparent, dependency-free **colour/pattern
  engine** that works offline on any device; it is a screening guide, not a
  lab test, and the result screen says so. A real trained model (PlantVillage
  style) can be added later by dropping the `.tflite` file into
  `assets/models/` — the code path is already in place.
- Disease photos stay in the app's documents folder and are removed together
  with their scan, matching the privacy-first, offline design.
- Next: **Phase 8+ — extra modules** (machinery, water turns, lease, pest
  diary, calculators, budgets, market rates, documents, search) and the final
  polish/release pass.

---

## Phase 7.1 — Real PlantVillage model bundled

### AI model
- Bundled a trained **PlantVillage** classifier
  (`assets/models/plant_disease_model.tflite`, 38 classes, MobileNetV2,
  ~11.5 MB) together with its class list (`assets/models/plant_labels.txt`).
- Confirmed the model signature: input `224×224×3` **float32 normalised to
  [-1, 1]** (`pixel / 127.5 − 1`), output a 38-class softmax. The `[-1, 1]`
  scaling was verified against the `[0, 1]` alternative (a healthy green leaf
  classifies as **"corn healthy"** at 0.86 with the correct scaling).
- `TfliteLeafModel` now loads the labels from the asset at runtime (so the
  model + labels pair can be swapped without code changes), preprocesses to
  [-1, 1], runs the interpreter and maps the winning class to the app's advice
  categories. The specific class name (e.g. **"Potato Late Blight"**) is shown
  on the result, history and recent-scan tiles, and is saved with each scan.
- The app tries the model first and **falls back to the offline colour engine**
  whenever the model/labels are missing or the native runtime is unavailable,
  so it still works everywhere.

### Model coverage (important)
- The PlantVillage model knows **38 classes across 14 crops**: apple, blueberry,
  cherry, corn/maize, grape, orange, peach, bell pepper, potato, raspberry,
  soybean, squash, strawberry and tomato.
- Pakistani staples such as **wheat, rice, cotton, sugarcane and mango are not
  in the model**, so predictions for those crops are unreliable. The result
  screen keeps its "guide only — confirm with an agriculture officer" notice.

### Safeguards against wrong scans
- **Non-leaf guard:** before any classifier runs, the photo must look like a
  leaf — it needs a minimum green/plant-colour coverage. A face, hand, wall,
  sky or soil is rejected with a **"Not a leaf"** message and tips for taking a
  better photo, instead of a confident but meaningless disease name.
- **Low-confidence guard:** when the model's top score is below 50% it is
  reported as **"Could not read the leaf"** rather than a wrong disease. The
  confidence bar is hidden when there is no meaningful score.
- Both guards fall through to the offline colour engine / "not a leaf"
  behaviour, so scanning a person or object now gives a clear, honest answer.

### Verified
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **154 tests passed** ✅ (mapping + label-persistence tests
  added)
- `flutter build apk --debug` → **built successfully**, and the APK contains
  `assets/flutter_assets/assets/models/plant_disease_model.tflite` and
  `plant_labels.txt` ✅

### Notes / next
- To retrain or replace the model, drop a new `plant_disease_model.tflite` (same
  input contract) and a matching `plant_labels.txt` (one class per line) into
  `assets/models/` — no code changes needed.

---

## Phase 8 — Extra modules: machinery, pest diary, lease, calculators & search

### Machinery & fuel (Module 12)
- New **Machinery** screen (`/machinery`) with two tabs: **Machines** and
  **Fuel log**. Machines carry a type (tractor, trolley, tube well, harvester,
  plough, harrow, cultivator, seeder, rotavator, sprayer, other), model, year,
  purchase cost and an in-use flag.
- New **Fuel log** entries record diesel as `litres × rate per litre` with
  optional running hours and a linked field; the per-machine summary shows the
  running cost while the purchase cost stays a one-off investment.
- Summary cards show **fuel cost** and **litres used**. Deleting a machine also
  removes its fuel log, so no orphan records stay in the money model.

### Pest diary (Module 13)
- New **Pest diary** (`/pests` + `/pests/add`): each sighting records the pest
  or disease, crop, field, **severity** (Low/Medium/High), **action taken**
  (Spray, Cultural, Biological, Monitoring, Other), product used, date and
  treatment cost.
- Severity filter chips, a **treatment-cost** total and a **high-severity**
  count; long-press to delete.

### Land lease / batai (Module 14)
- New **Land lease & batai** ledger (`/lease` + `/lease/add`): landlord,
  phone, field, area + unit, agreement type (**Cash rent / Batai (share) /
  Lease**), total rent (or agreed value), your share for batai, start/end dates.
- Shows **rent outstanding** and **land leased** (acres, unit-aware); each
  agreement has a progress bar plus **Add payment** and **Mark paid** actions.

### Farm calculators (Module 15)
- New **Farm calculators** screen (`/calculators`) with six live, offline
  calculators: **seed needed** (kg/bags/cost), **fertilizer** (bags, urea
  nitrogen, cost), **diesel / irrigation turn cost**, **break-even yield and
  expected profit**, **batai share** (maund + value) and a **unit converter**
  (acre/kanal/marla/hectare and kg/maund/ton).

### Global search (Module 16)
- New **Search** screen (`/search`, opened from the dashboard app-bar search
  icon and the More menu): type once to search **fields, harvests, sales,
  expenses, labour, stock, machinery, pest records, leases and reminders**.
  Type filter chips narrow the results; every hit links to its module.

### Money model (documented in `ExpenseStore`)
- `ExpenseStore.totalExpense()` now also counts **machinery fuel**
  (`litres × rate`), **pest-diary treatment costs** and **land-lease rent**
  (like credit payables), each exactly once. Purchase cost of a machine is an
  investment and stays out of the season profit.

### Created
- `lib/core/utils/machinery_store.dart` — `MachineItem` + `FuelRecord` +
  `MachineryStore`.
- `lib/core/utils/pest_store.dart` — `PestRecord` + `PestStore`.
- `lib/core/utils/lease_store.dart` — `LeaseRecord` + `LeaseStore`.
- `lib/core/utils/farm_calculators.dart` — pure offline calculators.
- `lib/features/machinery/{machinery_screen,add_machinery_screen,add_fuel_screen}.dart`
- `lib/features/pests/{pest_screen,add_pest_screen}.dart`
- `lib/features/lease/{lease_screen,add_lease_screen}.dart`
- `lib/features/calculators/calculator_screen.dart`
- `lib/features/search/search_screen.dart`
- `test/phase8_test.dart`, `test/phase8_widget_test.dart`

### Edited
- `lib/app/router.dart` — `/machinery`, `/machinery/add`, `/machinery/edit/:id`,
  `/machinery/fuel/add`, `/pests`, `/pests/add`, `/lease`, `/lease/add`,
  `/calculators`, `/search`.
- `lib/core/utils/expense_store.dart` — fuel + pest + lease in `totalExpense()`.
- `lib/core/localization/app_strings.dart` — ~150 new EN/UR keys plus
  `common_edit`.
- `lib/features/profile/profile_screen.dart` — Machinery, Pest diary, Lease,
  Calculators and Search entries.
- `lib/features/dashboard/dashboard_screen.dart` — search icon in the app bar.
- `lib/core/utils/demo_data.dart` — demo machines, fuel, pests and leases.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **178 tests passed** ✅

### Notes / next
- Water turns are covered by the existing Irrigation records, and budgets and
  Stock already shipped in earlier phases, so Phase 8 focuses on the genuinely
  missing modules. Onboarding/seasons and the final polish/release pass remain.

---

## Post-Phase 8 — Stock delete option & location-based weather

### Added
- `lib/core/utils/location_service.dart` — resolves the farm location for
  weather, **GPS-first** so the weather follows the device instead of one fixed
  city: GPS → last saved location → geocoded profile location → Sahiwal
  fallback. The resolved place is reverse-geocoded to a city label and always
  persisted so the dashboard and forecast share it.
- `test/phase4_widget_test.dart` — test for the visible stock delete option.

### Edited
- `lib/features/stock/stock_screen.dart` — each stock card now has a visible
  overflow (⋮) menu with **Edit** and **Delete** (long-press delete kept). The
  edit tap was extracted to `_openEdit`.
- `lib/features/weather/weather_screen.dart` — `_init` now always resolves the
  live location after painting the offline cache, and refreshes when the place
  changed or the cache is stale; `_refresh` accepts the resolved location so
  GPS is only read once. Replaced the inline (fixed-city) resolver with
  `LocationService`.
- `lib/core/utils/weather_store.dart` — `saveWeather` also stores the `lat`/`lon`
  the data belongs to; `loadWeather` returns them; `clearCache` clears them.
- `lib/core/localization/app_strings.dart` — added `your_location` (EN/UR).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **180 tests passed** ✅

---

## Post-Phase 8 — Correct "today's" rain chance in the weather advisory

### Fixed
- The weather screen's rain chance (and the rain / spray advice built from it)
  now counts only the **remaining hours of the current day**. Previously it
  scanned every hour of today including ones already past, so an evening screen
  could keep reporting a morning rain chance that had already passed and advise
  "rain likely today" when it was no longer possible.

### Added
- `WeatherService.maxRainChanceToday(hours, now)` — the highest rain
  probability among the upcoming hours of `now`'s day, `null` when the day has
  no hours left. Pure and unit-tested.
- `test/phase6_test.dart` — tests for the new helper (upcoming hours, ignoring
  past hours, and no-hour-of-day fallback).

### Edited
- `lib/features/weather/weather_screen.dart` — `_rainChance` delegates to
  `WeatherService.maxRainChanceToday` (falling back to the current hour).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **183 tests passed** ✅

---

## Post-Phase 8 — Lease agreement picture

### Added
- Land-lease agreements can now carry a **photo of the signed agreement**.
  The Add lease form has a "Take a photo" / "Choose from gallery" picker that
  saves the image into the app's documents folder (offline, like field photos);
  the saved lease card shows it as a thumbnail that opens full-screen
  (pinch-to-zoom).

### Edited
- `lib/core/utils/lease_store.dart` — `LeaseRecord` gained `photoPath`
  (constructor, `copyWith`, `toJson`, `fromJson`); `LeaseStore.add` accepts
  `photoPath`.
- `lib/features/lease/add_lease_screen.dart` — agreement-photo section with
  camera/gallery buttons, preview and remove; saves the path on submit.
- `lib/features/lease/lease_screen.dart` — lease card shows the agreement
  thumbnail (emoji fallback) and a full-screen viewer.
- `lib/core/localization/app_strings.dart` — added `lease_photo` (EN/UR).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **185 tests passed** ✅


---

## Post-Phase 8 — Duplicate field names and dropdown stability

### Fixed
- Field dropdowns across the app could crash when a user had two fields with the
  **same name** (e.g. after loading demo data twice, or manual duplicate names).
  The screen now shows a single entry per field name in dropdowns by using
  `FieldStore.uniqueFieldNames()` instead of raw field names.
- `FieldStore.loadFields()` now **deduplicates by field id** on load (keeps the
  first occurrence), preventing duplicate dropdown options from reappearing.
- `DemoDataService.load()` now **replaces any existing demo records** with the
  same id before adding fresh demo data, so loading demo data twice does not
  create duplicates.

### Edited
- `lib/core/utils/field_store.dart` — added `uniqueFieldNames()` (dedupes names,
  skips empty), and `loadFields()` now ignores repeated ids.
- `lib/features/expenses/add_expense_screen.dart`,
  `lib/features/labour/add_labour_screen.dart`,
  `lib/features/credit/add_credit_screen.dart`,
  `lib/features/pests/add_pest_screen.dart`,
  `lib/features/machinery/add_fuel_screen.dart`,
  `lib/features/lease/add_lease_screen.dart`,
  `lib/features/reminders/add_reminder_screen.dart`,
  `lib/features/leaf_scan/scan_result_screen.dart` — switched to
  `FieldStore.uniqueFieldNames()`.
- `lib/core/utils/demo_data.dart` — strip any existing demo records with matching
  ids before inserting the new demo set.

### Tests
- Added `test/field_dropdown_test.dart` covering id-dedup on load, demo-data
  idempotence, name deduplication and the Add Expense screen with duplicate
  names (no exceptions).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **186 tests passed** ✅


---

## Phase 9 — Onboarding & seasons

### Added
- `lib/core/utils/season_store.dart` — `Season` model (id, name, type,
  startDate, endDate, note) plus a per-user `SeasonStore` that persists the
  season list and the current season. Presets cover **Rabi** (Oct–Mar),
  **Kharif** (Apr–Sep) and **Zaid** (Mar–Jun), with `rabiName()` producing
  names like `Rabi 2026-27`.
- `lib/features/seasons/seasons_screen.dart` — season list with a current
  badge, add/edit dialog (name, type, two date pickers with validation), a
  one-tap **"Add the current season"** action, set-current, edit and delete.
  Deleting a season only removes the label, never any records.
- `/seasons` route in `lib/app/router.dart`, reachable from the Profile menu
  and a new **Seasons** tile in Settings.

### Changed
- `lib/features/dashboard/dashboard_screen.dart` — when a current season is
  set, the money card shows the season's income, expense and profit for the
  season's date range (falling back to the all-time totals when no season
  exists), and the profit line names the season.
- `lib/features/reports/reports_screen.dart` — the season filter now uses the
  current season's date range and labels the period with the season name.
- `lib/features/settings/settings_screen.dart` — shows the current season and
  links to the Seasons screen.
- `lib/features/auth/onboarding_screen.dart` — slide titles, bodies and the
  Skip / Next / Get Started buttons are now localized (English + Urdu RTL).
- `lib/core/localization/app_strings.dart` — added the season and onboarding
  keys in both languages (`seasons`, `season_current`, `season_none`,
  `season_suggested`, `season_add`, `season_name`, `season_type`,
  `season_start_date`, `season_end_date`, `season_set_current`,
  `season_current_chip`, `season_delete`, `season_delete_title`,
  `season_delete_message`, `season_saved`, `season_deleted`,
  `season_current_changed`, `season_name_required`, `season_dates_required`,
  `season_date_order`, `season_type_rabi|kharif|zaid|custom`, and the `onb_*`
  onboarding keys).

### Tests
- Added `test/phase9_test.dart` — suggestions and current-suggestion ranges,
  `contains()`, JSON round-trip, add/current/set-current, newest-first order,
  update, delete + fallback, and EN/UR key presence (10 tests).
- Added `test/phase9_widget_test.dart` — onboarding slides, the empty-state
  quick-add, the add form and empty-name validation (4 tests).

### Fixed
- Repaired `app_strings.dart` and `seasons_screen.dart` after a PowerShell
  `Get-Content`/`Set-Content -Encoding UTF8` round-trip corrupted the non-ASCII
  text; content restored losslessly and re-verified.

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **203 tests passed** ✅


---

## Phase 10 — Water turns & budgets

### Added
- `lib/core/utils/water_turn_store.dart` — `WaterTurn` model (field, source,
  date, start time, hours, status, note) and a per-user `WaterTurnStore` with
  add/update/set-status/delete, `forField()` and an `upcoming()` helper for the
  next 7 days. A turn is a **plan only** — changing its status never touches an
  irrigation record.
- `lib/features/water_turns/water_turns_screen.dart` — a "Next 7 days" section
  plus the full list, colour-coded status badges (Scheduled / Done / Missed),
  a mark-done / mark-missed / edit / delete menu and an add/edit dialog with a
  field picker, source picker, date & time pickers and hours.
- `lib/features/expenses/budgets_screen.dart` — **monthly category budgets**:
  a total-budget progress card, per-category progress bars with spent / left /
  over, an over-budget warning banner, and an add/edit/remove dialog.

### Changed
- `lib/core/utils/budget_store.dart` — added `categories` (matching the Add
  Expense categories) and `loadCategoryBudgets()` / `saveCategoryBudgets()` /
  `setCategoryBudget()` / `clearCategoryBudget()`.
- `lib/app/router.dart` — new `/water-turns` and `/budgets` routes.
- `lib/features/profile/profile_screen.dart` — **Water turns** and **Budgets**
  menu tiles.
- `lib/features/expenses/expenses_screen.dart` — a budgets shortcut in the app
  bar.
- `lib/core/localization/app_strings.dart` — added the water-turn and budget
  keys in English and Urdu (RTL).

### Tests
- Added `test/phase10_test.dart` — water-turn JSON, day parsing, add/load order,
  update, set-status, delete, `forField`, the 7-day `upcoming()` window, the
  category-budget set/update/remove/clear paths and the category list (13 tests).
- Added `test/phase10_widget_test.dart` — water-turns empty state + scheduling,
  the no-field guard, the category-budget add flow and the over-budget warning
  (4 tests).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **220 tests passed** ✅

---

## Phase 11 — Market rates (daily mandi prices)

### Added
- `lib/core/utils/market_rates_store.dart` — a `MarketRate` model (commodity,
  category, min/max/FQP in **rupees per quintal = 100 kg**, plus maund
  conversions) and a per-user `MarketRateStore` that caches the last downloaded
  **board** offline (`market_rates_board_<phone>`) and keeps the farmer's own
  **manual** prices (`market_rates_manual_<phone>`), with add / list / delete and
  a 6-hour freshness check.
- `lib/core/utils/market_rates_service.dart` — **AMIS Punjab** client
  (`amis.pk`, free government data, **no API key**). `fetchCity()` downloads one
  mandi's page and `parseBoard()` scrapes the price table (pure, so it is
  testable without the network). Includes the 68 Punjab mandi names/ids and
  a `cityByName()` helper.
- `lib/features/market_rates/market_rates_screen.dart` — the mandi board:
  a city card (mandi name, last-updated, source + "1 maund = 40 kg"), a
  **My prices** section for manual entries, a searchable board grouped into
  Grains / Vegetables / Fruits, an offline banner, and an add/edit manual-price
  dialog with quick crop chips.
- `android/app/src/main/res/xml/network_security_config.xml` — allows cleartext
  **only** for `amis.pk` (AMIS is HTTP-only), referenced from the manifest.

### Changed
- `lib/app/router.dart` — new `/market-rates` route.
- `lib/features/profile/profile_screen.dart` — **Market rates** menu tile.
- `lib/core/localization/app_strings.dart` — added the `market_*` keys in
  English and Urdu (RTL).

### Notes
- Offline-first: the last board is shown when the download fails, a banner says
  the prices may be out of date, and manual entry always works.
- AMIS has **no documented JSON API**; the parser targets its public HTML table
  and every network/parse failure is swallowed so the phone keeps working.

### Tests
- Added `test/phase11_test.dart` — board parsing (prices, categories, skipping
  no-trade `-` rows, garbled-name cleanup), quintal→maund conversion, the city
  list, board round-trip + freshness, manual add/list/delete ordering,
  `fromMaund`, clearing the board and both-language strings (8 tests).
- Added `test/phase11_widget_test.dart` — the empty state, adding a manual price
  through the dialog and the required-field validation (4 tests).

### Verification
- `flutter analyze` → **No issues found** ✅
- `flutter test` → **232 tests passed** ✅