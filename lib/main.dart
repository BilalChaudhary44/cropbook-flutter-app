
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'app/app_settings.dart';
import 'app/app_theme.dart';
import 'app/router.dart';
import 'core/database/local_database.dart';
import 'core/localization/app_strings.dart';
import 'core/utils/notification_service.dart';
import 'core/utils/reminder_scheduler.dart';
import 'core/utils/weather_alert_service.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/pin_lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  AuthService.startAuthListener();
  try {
    await FirebaseAuth.instance.authStateChanges().first.timeout(
          const Duration(seconds: 5),
        );
  } catch (_) {}

  // 2. Make sure stored data is up to date.
  await LocalDatabase.migrate();

  // 3. Load saved settings.
  await AppSettingsController.instance.load();

  // 4. Setup notifications.
  try {
    await NotificationService.init();
  } catch (_) {}

  // 5. Re-arm farmer reminders.
  unawaited(
    ReminderScheduler.rescheduleAll().catchError((_) {}),
  );

  // 6. Background weather check.
  unawaited(
    WeatherAlertService.runAndNotify().catchError((_) {}),
  );

  runApp(const CropBookApp());
}

class CropBookApp extends StatelessWidget {
  const CropBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettingsController.instance,
      builder: (context, _) {
        final settings = AppSettingsController.instance;

        return MaterialApp.router(
          title: 'CropBook',
          debugShowCheckedModeBanner: false,

          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,

          locale: settings.locale,
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: AppStrings.localizationsDelegates,

          routerConfig: AppRouter.router,

          builder: (context, child) {
            if (settings.pinEnabled && !settings.unlocked) {
              return const PinLockScreen();
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
