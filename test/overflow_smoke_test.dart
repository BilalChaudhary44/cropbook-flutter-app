// Renders each screen at a narrow phone width so Flutter reports any
// RenderFlex/layout overflow. This is a diagnostic harness: failing entries in
// the output name the exact file and overflow amount to fix.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/demo_data.dart';
import 'package:cropbook/core/utils/user_store.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:cropbook/features/auth/onboarding_screen.dart';
import 'package:cropbook/features/auth/login_screen.dart';
import 'package:cropbook/features/auth/signup_screen.dart';
import 'package:cropbook/features/dashboard/dashboard_screen.dart';
import 'package:cropbook/features/profile/profile_screen.dart';
import 'package:cropbook/features/fields/fields_screen.dart';
import 'package:cropbook/features/fields/add_field_screen.dart';
import 'package:cropbook/features/fields/field_details_screen.dart';
import 'package:cropbook/features/crops/crop_library_screen.dart';
import 'package:cropbook/features/crops/crop_detail_screen.dart';
import 'package:cropbook/features/crops/crop_calendar_screen.dart';
import 'package:cropbook/features/records/sowing_screen.dart';
import 'package:cropbook/features/records/fertilizer_screen.dart';
import 'package:cropbook/features/records/add_fertilizer_screen.dart';
import 'package:cropbook/features/records/irrigation_screen.dart';
import 'package:cropbook/features/activities/activities_screen.dart';
import 'package:cropbook/features/reminders/reminders_screen.dart';
import 'package:cropbook/features/reminders/add_reminder_screen.dart';
import 'package:cropbook/features/tips/tips_screen.dart';
import 'package:cropbook/features/expenses/expenses_screen.dart';
import 'package:cropbook/features/expenses/add_expense_screen.dart';
import 'package:cropbook/features/expenses/set_budget_screen.dart';
import 'package:cropbook/features/expenses/budgets_screen.dart';
import 'package:cropbook/features/harvest_sales/add_harvest_screen.dart';
import 'package:cropbook/features/harvest_sales/harvests_screen.dart';
import 'package:cropbook/features/harvest_sales/sales_screen.dart';
import 'package:cropbook/features/harvest_sales/add_sale_screen.dart';
import 'package:cropbook/features/labour/labour_screen.dart';
import 'package:cropbook/features/labour/add_labour_screen.dart';
import 'package:cropbook/features/stock/stock_screen.dart';
import 'package:cropbook/features/stock/add_stock_screen.dart';
import 'package:cropbook/features/credit/credit_screen.dart';
import 'package:cropbook/features/credit/add_credit_screen.dart';
import 'package:cropbook/features/reports/reports_screen.dart';
import 'package:cropbook/features/reports/crop_analytics_screen.dart';
import 'package:cropbook/features/settings/settings_screen.dart';
import 'package:cropbook/features/settings/about_screen.dart';
import 'package:cropbook/features/machinery/machinery_screen.dart';
import 'package:cropbook/features/machinery/add_machinery_screen.dart';
import 'package:cropbook/features/machinery/add_fuel_screen.dart';
import 'package:cropbook/features/pests/pest_screen.dart';
import 'package:cropbook/features/pests/add_pest_screen.dart';
import 'package:cropbook/features/lease/lease_screen.dart';
import 'package:cropbook/features/lease/add_lease_screen.dart';
import 'package:cropbook/features/calculators/calculator_screen.dart';
import 'package:cropbook/features/search/search_screen.dart';
import 'package:cropbook/features/seasons/seasons_screen.dart';
import 'package:cropbook/features/water_turns/water_turns_screen.dart';
import 'package:cropbook/features/market_rates/market_rates_screen.dart';
import 'package:cropbook/features/weather/weather_screen.dart';
import 'package:cropbook/features/weather/forecast_screen.dart';
import 'package:cropbook/features/weather/alerts_screen.dart';
import 'package:cropbook/features/leaf_scan/leaf_scan_screen.dart';
import 'package:cropbook/features/leaf_scan/scan_result_screen.dart';
import 'package:cropbook/features/leaf_scan/scan_history_screen.dart';

const _phone = '3001234567';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: screen, debugShowCheckedModeBanner: false),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('en');
    await UserStore.registerUser(
      fullName: 'Demo Farmer',
      phone: _phone,
      farmName: 'Green Farm',
      location: 'Sahiwal',
      landAcres: 12,
      password: 'secret123',
    );
    await UserStore.login(phone: _phone, password: 'secret123');
    await DemoDataService.load();
  });

  final screens = <String, Widget>{
    'OnboardingScreen': const OnboardingScreen(),
    'LoginScreen': const LoginScreen(),
    'SignupScreen': const SignupScreen(),
    'DashboardScreen': const DashboardScreen(),
    'ProfileScreen': const ProfileScreen(),
    'FieldsScreen': const FieldsScreen(),
    'AddFieldScreen': const AddFieldScreen(),
    'FieldDetailsScreen': const FieldDetailsScreen(fieldId: 'demo-f1'),
    'CropLibraryScreen': const CropLibraryScreen(),
    'CropDetailScreen': const CropDetailScreen(cropName: 'Wheat'),
    'CropCalendarScreen': const CropCalendarScreen(),
    'AddSowingScreen': const AddSowingScreen(),
    'FertilizerScreen': const FertilizerScreen(),
    'AddFertilizerScreen': const AddFertilizerScreen(),
    'IrrigationScreen': const IrrigationScreen(),
    'ActivitiesScreen': const ActivitiesScreen(),
    'RemindersScreen': const RemindersScreen(),
    'AddReminderScreen': const AddReminderScreen(),
    'TipsScreen': const TipsScreen(),
    'ExpensesScreen': const ExpensesScreen(),
    'AddExpenseScreen': const AddExpenseScreen(),
    'SetBudgetScreen': const SetBudgetScreen(),
    'BudgetsScreen': const BudgetsScreen(),
    'AddHarvestScreen': const AddHarvestScreen(),
    'HarvestsScreen': const HarvestsScreen(),
    'SalesScreen': const SalesScreen(),
    'AddSaleScreen': const AddSaleScreen(),
    'LabourScreen': const LabourScreen(),
    'AddLabourScreen': const AddLabourScreen(),
    'StockScreen': const StockScreen(),
    'AddStockScreen': const AddStockScreen(),
    'CreditScreen': const CreditScreen(),
    'AddCreditScreen': const AddCreditScreen(),
    'ReportsScreen': const ReportsScreen(),
    'CropAnalyticsScreen': const CropAnalyticsScreen(),
    'SettingsScreen': const SettingsScreen(),
    'AboutScreen': const AboutScreen(),
    'MachineryScreen': const MachineryScreen(),
    'AddMachineryScreen': const AddMachineryScreen(),
    'AddFuelScreen': const AddFuelScreen(),
    'PestScreen': const PestScreen(),
    'AddPestScreen': const AddPestScreen(),
    'LeaseScreen': const LeaseScreen(),
    'AddLeaseScreen': const AddLeaseScreen(),
    'CalculatorScreen': const CalculatorScreen(),
    'SearchScreen': const SearchScreen(),
    'SeasonsScreen': const SeasonsScreen(),
    'WaterTurnsScreen': const WaterTurnsScreen(),
    'MarketRatesScreen': const MarketRatesScreen(),
    'WeatherScreen': const WeatherScreen(),
    'ForecastScreen': const ForecastScreen(),
    'AlertsScreen': const AlertsScreen(),
    'LeafScanScreen': const LeafScanScreen(),
    'ScanResultScreen': const ScanResultScreen(),
    'ScanHistoryScreen': const ScanHistoryScreen(),
  };

  screens.forEach((name, screen) {
    testWidgets('no overflow: $name', (tester) async {
      await _pump(tester, screen);
    });
  });
}
