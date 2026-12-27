# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users
Pakistani smallholder farmers managing their own fields and crops, tracking expenses and income, and making day-to-day farm decisions.

## Product Purpose
CropBook is a free, offline-first farm management app that keeps field, crop, cost and sale records in one place and shows farmers their real profit in Rupees using local units (acres, kanal, marla, maund per acre).

## Positioning
Offline-first, on-device AI leaf disease detection with Pakistan-specific features (Urdu/RTL, local units, AMIS Punjab mandi rates) — works 100% offline with all data stored locally.

## Operating Context
Field operations in rural Pakistan, often with limited/no internet connectivity. Farmers work in English or Urdu, use traditional units, need quick access to records on mobile devices.

## Capabilities and Constraints
- 100% offline-first with local storage (SharedPreferences/JSON)
- Supports English and Urdu with RTL layout
- Uses local units (acres/kanal/marla/maund) and PKR
- On-device AI leaf scan (PlantVillage model)
- AMIS Punjab mandi rates cached offline with manual fallback
- Free, no API keys required for core features
- Flutter multi-platform (Android/iOS/web) but primary mobile

## Brand Commitments
Name: CropBook. Free, offline-first, farmer-focused for Pakistan market.

## Evidence on Hand
- Full feature set implemented (20 modules as documented in README)
- PlantVillage TFLite model bundled in assets/models/
- AMIS Punjab integration for market rates
- Comprehensive test suite exists
- CHANGELOG shows Phases 1-11 complete

## Product Principles
1. Offline-first: All core functionality works without internet
2. Local-first: Data stays on device, user owns their records
3. Pakistan-centric: Use local units, languages, and data sources
4. Practical: Focus on real profit tracking in currency farmers understand
5. Accessible: Bilingual support, works on affordable devices
