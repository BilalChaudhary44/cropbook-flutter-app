import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/data/tips.dart';
import 'package:cropbook/core/utils/reminder_scheduler.dart';
import 'package:cropbook/core/utils/reminder_store.dart';

const _phone = '3001234567';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  group('ReminderStore', () {
    test('add stores a reminder and returns it with an id', () async {
      final r = await ReminderStore.add(
        title: 'Irrigate Field A',
        type: 'irrigation',
        due: DateTime.now().add(const Duration(hours: 3)),
        fieldName: 'Field A',
        note: 'Canal turn at 6pm',
      );

      expect(r.id.isNotEmpty, isTrue);
      expect(r.notifId, greaterThan(0));

      final list = await ReminderStore.load();
      expect(list, hasLength(1));
      expect(list.first.title, 'Irrigate Field A');
      expect(list.first.type, 'irrigation');
      expect(list.first.fieldName, 'Field A');
      expect(list.first.done, isFalse);
      expect(list.first.read, isFalse);
    });

    test('unreadCount, markRead and markAllRead work', () async {
      await ReminderStore.add(
        title: 'A',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 1)),
      );
      await ReminderStore.add(
        title: 'B',
        type: 'payment',
        due: DateTime.now().add(const Duration(days: 2)),
      );

      expect(await ReminderStore.unreadCount(), 2);

      final first = (await ReminderStore.load()).first;
      await ReminderStore.markRead(first.id);
      expect(await ReminderStore.unreadCount(), 1);

      await ReminderStore.markAllRead();
      expect(await ReminderStore.unreadCount(), 0);
    });

    test('toggleDone flips the done flag', () async {
      final r = await ReminderStore.add(
        title: 'Spray',
        type: 'spray',
        due: DateTime.now().add(const Duration(days: 1)),
      );
      await ReminderStore.toggleDone(r.id);
      final reloaded = (await ReminderStore.load()).first;
      expect(reloaded.done, isTrue);
    });

    test('delete removes a reminder', () async {
      final r = await ReminderStore.add(
        title: 'Temp',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 1)),
      );
      await ReminderStore.delete(r.id);
      expect(await ReminderStore.load(), isEmpty);
    });

    test('upcoming excludes done and past reminders, sorted by due', () async {
      await ReminderStore.add(
        title: 'Past',
        type: 'custom',
        due: DateTime.now().subtract(const Duration(days: 1)),
      );
      await ReminderStore.add(
        title: 'Later',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 5)),
      );
      final doneSoon = await ReminderStore.add(
        title: 'DoneSoon',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 1)),
      );
      await ReminderStore.toggleDone(doneSoon.id);
      await ReminderStore.add(
        title: 'Sooner',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 2)),
      );

      final upcoming = await ReminderStore.upcoming();
      expect(upcoming.map((r) => r.title).toList(), ['Sooner', 'Later']);
    });

    test('sorted puts pending before done', () async {
      final a = await ReminderStore.add(
        title: 'Done one',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 1)),
      );
      await ReminderStore.toggleDone(a.id);
      await ReminderStore.add(
        title: 'Pending one',
        type: 'custom',
        due: DateTime.now().add(const Duration(days: 3)),
      );

      final sorted = await ReminderStore.sorted();
      expect(sorted.first.title, 'Pending one');
      expect(sorted.last.title, 'Done one');
    });
  });

  group('ReminderScheduler', () {
    test('schedule tolerates a platform without notifications', () async {
      final r = await ReminderStore.add(
        title: 'Test',
        type: 'custom',
        due: DateTime.now().add(const Duration(hours: 1)),
      );
      // Should not throw even though the notification plugin is unavailable.
      await ReminderScheduler.schedule(r);
      await ReminderScheduler.cancel(r);
      await ReminderScheduler.rescheduleAll();
    });
  });

  group('Tips', () {
    test('every tip has English + Urdu text and a known category', () {
      expect(Tips.all, isNotEmpty);
      for (final tip in Tips.all) {
        expect(tip.title.isNotEmpty, isTrue);
        expect(tip.body.isNotEmpty, isTrue);
        expect(tip.titleUr.isNotEmpty, isTrue);
        expect(tip.bodyUr.isNotEmpty, isTrue);
        expect(Tips.categories.contains(tip.category), isTrue);
      }
    });

    test('byCategory filters, and all returns everything', () {
      expect(Tips.byCategory('all').length, Tips.all.length);
      final irr = Tips.byCategory('irrigation');
      expect(irr, isNotEmpty);
      expect(irr.every((t) => t.category == 'irrigation'), isTrue);
    });

    test('titleFor/bodyFor fall back to English and switch to Urdu', () {
      final tip = Tips.all.first;
      expect(tip.titleFor(false), tip.title);
      expect(tip.titleFor(true), tip.titleUr);
      expect(tip.bodyFor(true), tip.bodyUr);
    });

    test('today returns one of the tips', () {
      expect(Tips.all.contains(Tips.today()), isTrue);
    });
  });
}
