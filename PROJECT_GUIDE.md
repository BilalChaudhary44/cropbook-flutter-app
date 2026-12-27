# CropBook — Simple Guide (Easy English)

This file explains what CropBook **does**. Read it once and you can describe the
whole app to anyone — a teacher, a farmer, or a friend.

---

## 1. What CropBook does

CropBook is a **farm record phone app** for farmers in Pakistan. It does the
following:

- It saves every detail of the farm: fields, crops, work, costs, harvest, sales.
- It adds all the money up and shows the farmer the **real profit in Rupees**.
- It uses the units farmers use: **acre, kanal, marla, maund per acre, PKR**.
- It shows the weather and simple farming advice.
- It reads a photo of a leaf and tells the farmer the likely disease.
- It reminds the farmer about irrigation, fertilizer, spray, harvest and
  payments.
- It speaks **English and Urdu**, and flips the layout for right-to-left Urdu.
- It runs on Android and iPhone and keeps working **with no internet**.
- It keeps every record safely **inside the phone**.

Think of it as a **"khata book" (ledger) plus a farm helper** living inside a
phone.

---

## 2. Explain it in 1 minute (when someone asks)

> "CropBook is a free app that runs on a farmer's phone. The farmer saves each
> field, every seed, fertilizer and water cost, the harvest, and the sale. The
> app adds it all up and shows the real profit in Rupees. It shows the weather,
> gives farming tips in Urdu and English, reminds the farmer about work, and
> looks at a photo of a leaf to name the likely disease. Everything lives on the
> farmer's own phone, so it keeps working without internet."

---

## 3. Who uses it

- Small and medium farmers in Pakistan.
- Farmers who prefer **Urdu** instead of English.
- Farmers with a normal Android phone in areas with weak internet.

---

## 4. How the app behaves (the simple flow)

1. The farmer opens the app and sees the **Home dashboard** with profit, weather
   and today's work.
2. They add their **fields** and **crops** once.
3. As work happens, they record **activities** (sowing, fertilizer, irrigation)
   and **expenses**. The costs flow in automatically.
4. At harvest time they record the **harvest** and the **sales**.
5. The app shows **reports** and lets them export a **PDF** or **CSV**.
6. Any time, they open the **Weather** screen, the **Leaf Scan**, the **Tips**,
   or their **Reminders**.
7. Every bit of data is saved on the phone instantly and is still there next time
   they open the app.

---

## 5. What each module does (in simple words)

**1. Farm Dashboard (home screen)**
Shows a greeting, this season's profit, income and expense, the current weather,
a chart of income vs expense for the last 6 months, a tip of the day, the budget,
quick buttons for common tasks, and the work coming in the next 7 days.

**2. Fields & Crops**
Saves each field with its name, size (acre/kanal/marla), soil, water source, crop
variety, season, dates, notes, a photo, and a map pin. Opening a field shows its
overview, activities, expenses, harvest and notes on separate tabs. It also
provides an offline crop library and a crop calendar showing what to sow and when.

**3. Activities (Sowing / Fertilizer / Irrigation)**
Records every farm activity with its cost, shows them together in one timeline
with type filters and season totals, and sends those costs straight into Expenses.

**4. Expenses & Finance**
Groups spending by category, tracks a budget, draws charts, and follows profit.
It also runs a labour register (worker wages), a stock list (seeds, fertilizer,
medicines with in/out movements), and a credit (udhaar) ledger showing what the
farmer owes and what is owed to them. All of it feeds one money picture.

**5. Harvest & Sales**
Records the harvest and shows yield per acre compared with last season and the
average. Records sales with partial payments (money received and money still
remaining) and saves buyer names.

**6. Reports**
Shows profit and loss for each crop and each field, a monthly chart, and filters
for Season / Year / Custom. It exports the result as a PDF or CSV file for
printing, sharing or opening in Excel.

**7. Weather**
Fetches free weather and shows an hourly strip, the UV index, a farm advisory
(what to do today), and a 7-day forecast with range bars. It creates simple field
alerts and a rain reminder, and keeps the last result for 10 minutes so it stays
useful when the internet drops.

**8. AI Leaf Scan**
Takes or picks a photo of a leaf and names the likely disease right on the phone.
It shows the disease, its confidence, its severity, and treatment advice in
English and Urdu, and keeps a history of every scan. Section 6 explains this fully.

**9. Tips & Yield**
Provides a crop guide and farming tips in English and Urdu, organised by category.

**10. Reminders / Notifications**
Schedules local reminders for irrigation, fertilizer, spray, harvest and payments,
shows a phone notification at the right time, and tracks which ones are unread.

**11. Settings & Extras**
Holds the profile, language choice, theme, units, backup and restore, a PIN lock
for privacy, the current season, and a demo-data button that fills the app with
sample records to try it out.

**12. Seasons & Onboarding**
Lets the farmer keep their seasons (Rabi, Kharif, Zaid or a custom one), each
with a name and date range, and marks one as the **current season**. The
dashboard and the season filter in Reports then use that season. A short
onboarding tour explains the app the first time it opens (in English or Urdu).

**13. Water Turns (warabandi)**
Plans which field gets water, from where (canal, tubewell or rain), on which
day and for how long. A "next 7 days" list shows what is coming, and each turn
can be marked Scheduled, Done or Missed. It is only a plan, so changing it never
changes an irrigation record.

**14. Budgets**
Lets the farmer set a **monthly limit for each spending category** (seeds,
fertilizer, labour, fuel and so on). Every category shows how much has been
spent this month, how much is left, and a warning when it goes over budget.

**15. Market Rates**
Shows the **daily mandi (wholesale) price** for crops. It downloads free prices
from **AMIS Punjab** (the government's daily market price service - no login,
no payment) for the farmer's nearest mandi, keeps a copy on the phone so it
still works **offline**, and shows the price **per maund (40 kg)** as well as
per 100 kg. If a crop or mandi is missing, the farmer can **type in their own
price**, which is saved with the others.

**Bottom navigation** (the buttons at the bottom): Home, Fields, Finance,
Weather, More.

---

## 6. What the AI Leaf Scan does (step by step)

1. The farmer takes a photo of a leaf or picks one from the gallery.
2. The app studies the photo. It confirms it is looking at a leaf; when the photo
   shows something else, it asks for a leaf photo so the farmer gets a sensible
   answer.
3. For a leaf, the app runs a trained AI model **on the phone** and produces the
   most likely disease, along with the exact name it matched (for example,
   "Potato Late Blight").
4. It shows how confident it is and how serious the problem looks.
5. It shows **what to do** — treatment steps in English and Urdu.
6. The farmer can save the scan with a field name and a note, and find it later in
   the scan history.
7. The model recognises **38 leaf diseases across 14 crops**: apple, blueberry,
   cherry, corn/maize, grape, orange, peach, bell pepper, potato, raspberry,
   soybean, squash, strawberry and tomato.
8. When the AI is uncertain, the app reports a low-confidence "could not read"
   result that asks for a clearer, closer photo.
9. When the AI model is unavailable (for example, on a computer while testing),
   the app uses a built-in **colour engine** that reads the leaf's colours
   (green, white, yellow, orange, brown, dark) and still gives a rough guess, so
   the feature keeps working everywhere.

Every leaf result is shown as a helpful guide, and the screen advises confirming
with an agriculture officer before spraying.

---

## 7. What it is built with (tech, in simple words)

- **Flutter** builds the app once and runs it on both Android and iPhone.
- **Material 3** gives the buttons, cards and colours their look.
- **shared_preferences** saves all the data on the phone as simple text (JSON).
- **go_router** moves between screens.
- **fl_chart** draws the charts.
- **flutter_map** with free map tiles draws the optional field map.
- **flutter_local_notifications** shows the reminders.
- **pdf** and **printing** make the PDF reports.
- **tflite_flutter** and **image** run the leaf AI on the phone.
- **Open-Meteo** provides the free weather, and **OpenStreetMap** provides the
  free map tiles (used by the optional field map).
- Every package used is **free** — no paid keys, no credit card.

---

## 8. Data and privacy (in simple words)

- The app saves everything **on the phone** in a small storage area.
- It works with the weather service and the optional map, and everything else
  runs offline, including the map pin location.
- **Backup and Restore** in Settings lets the farmer save a backup file and bring
  the data back later, which helps when changing phones.
- The data stays with the farmer on their own device.

---

## 9. How to run the app (for developers)

```bash
# Get the code packages ready
flutter pub get

# Run on a connected phone or emulator
flutter run

# Check the code and run the tests
flutter analyze
flutter test
```

To build an installable file (APK) for a phone:

```bash
flutter build apk --release
# the file appears here: build/app/outputs/flutter-apk/app-release.apk
```

The project uses **Flutter 3.32+** (Dart 3.8+).

---

## 10. How the code is organised (folder map)

```
cropbook/
  lib/
    main.dart              the app starts here (settings, language, theme)
    app/                   theme, settings, navigation, main screen
    core/
      database/            local storage and backup
      data/                offline content (crop list, tips, disease list)
      localization/        all English + Urdu words in one file
      utils/               helper code (units, money, dates, stores, leaf AI)
      widgets/             shared building blocks (buttons, tiles, charts)
    features/              one folder for each module (fields, expenses,
                           weather, leaf_scan, and so on)
  assets/                  images and the AI model files
  test/                    the tests that keep the app working
  CHANGELOG.md             the history of what changed and when
  README.md                quick technical overview
  PROJECT_GUIDE.md         this simple guide
```

---

## 11. What the app can do today, and what it will do next

**Working now:** the setup, the dashboard, fields and crops, activities,
reminders, tips, expenses, labour, stock, credit, harvest, sales, reports (with
PDF + CSV), weather, the AI Leaf Scan with a real trained model, the extra
modules (machinery, pest diary, lease, calculators, search), onboarding,
seasons, water turns, monthly budgets and daily market rates.

**Coming next:** more helpful modules — crop storage and documents. Then a
round of polishing, more tests, and a release guide.

---

## 12. Common questions (with simple answers)

**Q: What does it do without internet?**
A: Everything — records, profit, reports, tips, reminders, the leaf scan and the
saved weather all work offline.

**Q: Where does my data live?**
A: On the phone, in its own storage area, saved the moment you enter it.

**Q: What does the leaf scan give me?**
A: The likely disease name, how confident it is, how serious it looks, and what to
do — in English and Urdu.

**Q: What happens if I photograph my face by mistake?**
A: The app asks for a leaf photo and invites you to try again, so you get a
useful answer.

**Q: How do I use it in Urdu?**
A: Pick Urdu in Settings and the whole layout flips to right-to-left.

**Q: What does it cost?**
A: It is free to use.

**Q: How do I move my records to a new phone?**
A: Settings, then Data, then make a backup file and restore it on the new phone.

---

## 13. One-line summary

**CropBook is a free, offline farm record app for Pakistan that saves fields,
costs, work and sales, shows real profit in Rupees, and reads a leaf photo to
name a crop disease — all in English and Urdu, all on the farmer's own phone.**
