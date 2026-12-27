import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Handles showing device notifications for weather alerts and reminders.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// The app is aimed at Pakistan, so reminders are scheduled in Pakistan
  /// Standard Time. Using a fixed zone avoids an extra package and keeps
  /// everything working offline.
  static const String _localZone = 'Asia/Karachi';

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'cropbook_reminders',
    'Farm reminders',
    channelDescription: 'Irrigation, fertilizer and payment reminders',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  );

  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
    iOS: DarwinNotificationDetails(),
  );

  /// Initialize the notification plugin and the timezone database.
  /// Call once at app start. Safe to call more than once.
  static Future<void> init() async {
    if (_initialized) return;

    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(_localZone));
    } catch (_) {
      // Unknown zone (very unlikely) — fall back to UTC.
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);

    // Ask permission on Android 13+
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();

    _initialized = true;
  }

  /// Show a simple notification immediately.
  static Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.show(id, title, body, _details);
  }

  /// Schedule a notification for a future [when]. If [when] is in the past it
  /// is shown immediately instead so the farmer still sees it.
  ///
  /// Uses an inexact alarm, which needs no special Android permission and is
  /// accurate enough for farm reminders.
  static Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    await init();

    final now = DateTime.now();
    if (!when.isAfter(now)) {
      await show(id: id, title: title, body: body);
      return;
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Cancel a single scheduled notification.
  static Future<void> cancel(int id) async {
    await init();
    await _plugin.cancel(id);
  }

  /// Cancel every scheduled notification.
  static Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}