import 'notification_service.dart';
import 'reminder_store.dart';

/// Turns stored [Reminder]s into scheduled device notifications.
///
/// All calls are best-effort: if notifications are unavailable (permission
/// denied, desktop/test environment) the reminder is still saved in
/// [ReminderStore], so the data is never lost.
class ReminderScheduler {
  /// Schedules a single reminder for its due time.
  static Future<void> schedule(Reminder reminder) async {
    if (reminder.done) return;
    try {
      await NotificationService.schedule(
        id: reminder.notifId,
        title: reminder.title.isEmpty ? 'CropBook reminder' : reminder.title,
        body: reminder.note.isEmpty
            ? _typeBody(reminder.type)
            : reminder.note,
        when: reminder.due,
      );
    } catch (_) {
      // Notifications not available here — ignore.
    }
  }

  static Future<void> cancel(Reminder reminder) async {
    try {
      await NotificationService.cancel(reminder.notifId);
    } catch (_) {
      // ignore
    }
  }

  /// Cancels every scheduled reminder and re-schedules the pending ones.
  /// Called at app start so reminders survive a reboot or reinstall.
  static Future<void> rescheduleAll() async {
    try {
      await NotificationService.cancelAll();
    } catch (_) {
      // ignore
    }

    final reminders = await ReminderStore.upcoming();
    for (final r in reminders) {
      await schedule(r);
    }
  }

  static String _typeBody(String type) {
    switch (type) {
      case 'irrigation':
        return 'Time to irrigate your field.';
      case 'fertilizer':
        return 'Time to apply fertilizer.';
      case 'spray':
        return 'Time to spray your crop.';
      case 'harvest':
        return 'Harvest may be due. Check your crop.';
      case 'payment':
        return 'Follow up on a pending payment.';
      default:
        return 'You have a farm reminder.';
    }
  }
}
