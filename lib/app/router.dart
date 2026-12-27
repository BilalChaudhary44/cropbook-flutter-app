import 'package:go_router/go_router.dart';
import '../core/utils/scan_store.dart';
import '../features/auth/splash_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/auth_service.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/fields/fields_screen.dart';
import '../features/fields/add_field_screen.dart';
import '../features/fields/field_details_screen.dart';
import '../features/crops/crop_library_screen.dart';
import '../features/crops/crop_detail_screen.dart';
import '../features/crops/crop_calendar_screen.dart';
import '../features/records/sowing_screen.dart';
import '../features/records/fertilizer_screen.dart';
import '../features/records/add_fertilizer_screen.dart';
import '../features/records/irrigation_screen.dart';
import '../features/activities/activities_screen.dart';
import '../features/reminders/reminders_screen.dart';
import '../features/reminders/add_reminder_screen.dart';
import '../features/tips/tips_screen.dart';
import '../features/expenses/expenses_screen.dart';
import '../features/expenses/add_expense_screen.dart';
import '../features/expenses/set_budget_screen.dart';
import '../features/expenses/budgets_screen.dart';
import '../features/expenses/expense_model.dart';
import '../features/harvest_sales/add_harvest_screen.dart';
import '../features/harvest_sales/harvests_screen.dart';
import '../features/harvest_sales/sales_screen.dart';
import '../features/harvest_sales/add_sale_screen.dart';
import '../features/labour/labour_screen.dart';
import '../features/labour/add_labour_screen.dart';
import '../features/stock/stock_screen.dart';
import '../features/stock/add_stock_screen.dart';
import '../features/credit/credit_screen.dart';
import '../features/credit/add_credit_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/reports/crop_analytics_screen.dart';
import '../features/weather/weather_screen.dart';
import '../features/weather/forecast_screen.dart';
import '../features/weather/alerts_screen.dart';
import '../features/leaf_scan/leaf_scan_screen.dart';
import '../features/leaf_scan/scan_result_screen.dart';
import '../features/leaf_scan/scan_history_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/about_screen.dart';
import '../features/machinery/machinery_screen.dart';
import '../features/machinery/add_machinery_screen.dart';
import '../features/machinery/add_fuel_screen.dart';
import '../features/pests/pest_screen.dart';
import '../features/pests/add_pest_screen.dart';
import '../features/lease/lease_screen.dart';
import '../features/lease/add_lease_screen.dart';
import '../features/calculators/calculator_screen.dart';
import '../features/search/search_screen.dart';
import '../features/seasons/seasons_screen.dart';
import '../features/water_turns/water_turns_screen.dart';
import '../features/market_rates/market_rates_screen.dart';

class AppRouter {
  static const _publicRoutes = {
    '/splash',
    '/onboarding',
    '/login',
    '/signup',
  };

  static final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: AuthService.authRevision,
    redirect: (_, state) {
      if (_publicRoutes.contains(state.uri.path)) return null;
      if (!AuthService.isSignedIn) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(
          path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/home', builder: (_, __) => const DashboardScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/fields', builder: (_, __) => const FieldsScreen()),
      GoRoute(path: '/fields/add', builder: (_, __) => const AddFieldScreen()),
      GoRoute(
        path: '/fields/edit/:id',
        builder: (_, state) => AddFieldScreen(
          fieldId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/fields/:id',
        builder: (_, state) => FieldDetailsScreen(
          fieldId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(path: '/crops', builder: (_, __) => const CropLibraryScreen()),
      GoRoute(
          path: '/crops/calendar',
          builder: (_, __) => const CropCalendarScreen()),
      GoRoute(
        path: '/crops/:name',
        builder: (_, state) => CropDetailScreen(
          cropName: Uri.decodeComponent(state.pathParameters['name'] ?? ''),
        ),
      ),
      GoRoute(
          path: '/records/sowing/add',
          builder: (_, __) => const AddSowingScreen()),
      GoRoute(
          path: '/records/fertilizer',
          builder: (_, __) => const FertilizerScreen()),
      GoRoute(
          path: '/records/fertilizer/add',
          builder: (_, __) => const AddFertilizerScreen()),
      GoRoute(
          path: '/records/irrigation/add',
          builder: (_, __) => const IrrigationScreen()),
      GoRoute(
          path: '/activities', builder: (_, __) => const ActivitiesScreen()),
      GoRoute(path: '/reminders', builder: (_, __) => const RemindersScreen()),
      GoRoute(
        path: '/reminders/add',
        builder: (_, state) => AddReminderScreen(
          initialTitle: state.uri.queryParameters['title'] ?? '',
          initialType: state.uri.queryParameters['type'] ?? 'custom',
        ),
      ),
      GoRoute(path: '/tips', builder: (_, __) => const TipsScreen()),
      GoRoute(path: '/expenses', builder: (_, __) => const ExpensesScreen()),
      GoRoute(
        path: '/expenses/add',
        builder: (_, state) {
          final extra = state.extra;
          if (extra is Expense) return AddExpenseScreen(initialExpense: extra);
          return const AddExpenseScreen();
        },
      ),
      GoRoute(
        path: '/expenses/edit/:id',
        builder: (_, state) => AddExpenseScreen(
          expenseId: state.pathParameters['id'],
        ),
      ),
      GoRoute(path: '/budget/set', builder: (_, __) => const SetBudgetScreen()),
      GoRoute(path: '/budgets', builder: (_, __) => const BudgetsScreen()),
      GoRoute(path: '/labour', builder: (_, __) => const LabourScreen()),
      GoRoute(path: '/labour/add', builder: (_, __) => const AddLabourScreen()),
      GoRoute(path: '/stock', builder: (_, __) => const StockScreen()),
      GoRoute(path: '/stock/add', builder: (_, __) => const AddStockScreen()),
      GoRoute(
        path: '/stock/edit/:id',
        builder: (_, state) => AddStockScreen(
          itemId: state.pathParameters['id'],
        ),
      ),
      GoRoute(path: '/credit', builder: (_, __) => const CreditScreen()),
      GoRoute(path: '/credit/add', builder: (_, __) => const AddCreditScreen()),
      GoRoute(
          path: '/harvest/add', builder: (_, __) => const AddHarvestScreen()),
      GoRoute(path: '/harvests', builder: (_, __) => const HarvestsScreen()),
      GoRoute(path: '/sales', builder: (_, __) => const SalesScreen()),
      GoRoute(path: '/sales/add', builder: (_, __) => const AddSaleScreen()),
      GoRoute(path: '/reports', builder: (_, __) => const ReportsScreen()),
      GoRoute(
        path: '/reports/crop/:id',
        builder: (_, state) => CropAnalyticsScreen(
          initialCrop: Uri.decodeComponent(state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(path: '/weather', builder: (_, __) => const WeatherScreen()),
      GoRoute(
          path: '/weather/forecast',
          builder: (_, __) => const ForecastScreen()),
      GoRoute(
          path: '/weather/alerts', builder: (_, __) => const AlertsScreen()),
      GoRoute(
        path: '/leaf-scan',
        builder: (_, __) => const LeafScanScreen(),
      ),
      GoRoute(
        path: '/leaf-scan/result',
        builder: (_, state) {
          final extra = state.extra;
          if (extra is ScanRecord) return ScanResultScreen(record: extra);
          return ScanResultScreen(
            imagePath:
                extra is String ? extra : state.uri.queryParameters['path'],
          );
        },
      ),
      GoRoute(
        path: '/leaf-scan/history',
        builder: (_, __) => const ScanHistoryScreen(),
      ),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
      GoRoute(path: '/machinery', builder: (_, __) => const MachineryScreen()),
      GoRoute(
          path: '/machinery/add',
          builder: (_, __) => const AddMachineryScreen()),
      GoRoute(
        path: '/machinery/edit/:id',
        builder: (_, state) => AddMachineryScreen(
          machineId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/machinery/fuel/add',
        builder: (_, state) => AddFuelScreen(
          machineId: state.uri.queryParameters['machine'],
        ),
      ),
      GoRoute(path: '/pests', builder: (_, __) => const PestScreen()),
      GoRoute(path: '/pests/add', builder: (_, __) => const AddPestScreen()),
      GoRoute(path: '/lease', builder: (_, __) => const LeaseScreen()),
      GoRoute(path: '/lease/add', builder: (_, __) => const AddLeaseScreen()),
      GoRoute(
          path: '/calculators', builder: (_, __) => const CalculatorScreen()),
      GoRoute(path: '/seasons', builder: (_, __) => const SeasonsScreen()),
      GoRoute(
          path: '/water-turns', builder: (_, __) => const WaterTurnsScreen()),
      GoRoute(
          path: '/market-rates', builder: (_, __) => const MarketRatesScreen()),
      GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    ],
  );
}
