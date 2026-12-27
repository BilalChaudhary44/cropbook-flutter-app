import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/reminder_scheduler.dart';
import '../../core/utils/reminder_store.dart';

/// The notifications / reminders page. Shows irrigation, fertilizer, spray
/// and payment reminders, with unread ones highlighted.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  List<Reminder> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await ReminderStore.sorted();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  Future<void> _markAllRead() async {
    await ReminderStore.markAllRead();
    await _load();
  }

  Future<void> _open(Reminder r) async {
    if (!r.read) {
      await ReminderStore.markRead(r.id);
      await _load();
    }
  }

  Future<void> _toggleDone(Reminder r) async {
    await ReminderStore.toggleDone(r.id);
    if (r.done) {
      await ReminderScheduler.schedule(r.copyWith(done: false));
    } else {
      await ReminderScheduler.cancel(r);
    }
    await _load();
  }

  Future<void> _delete(Reminder r) async {
    final ok = await confirmDelete(context, title: 'Delete reminder?');
    if (!ok) return;
    await ReminderScheduler.cancel(r);
    await ReminderStore.delete(r.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final now = DateTime.now();
    final upcoming = _all.where((r) => !r.done).toList();
    final past = _all.where((r) => r.done).toList();
    final unread = _all.where((r) => !r.read).length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('reminders')),
        actions: [
          if (unread > 0)
            IconButton(
              tooltip: t.t('mark_all_read'),
              onPressed: _markAllRead,
              icon: const Icon(Icons.done_all),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _all.isEmpty
              ? _empty(t)
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (upcoming.isNotEmpty) ...[
                      _section(t.t('upcoming_reminders')),
                      ...upcoming.map((r) => _card(r, now, t)),
                    ],
                    if (past.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _section(t.t('past_reminders')),
                      ...past.map((r) => _card(r, now, t)),
                    ],
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/reminders/add');
          _load();
        },
        icon: const Icon(Icons.add_alert_outlined),
        label: Text(t.t('add_reminder')),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary(context),
        ),
      ),
    );
  }

  Widget _empty(AppStrings t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.notifications_none, size: 33, color: AppTheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              t.t('no_reminders'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.t('no_reminders_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(Reminder r, DateTime now, AppStrings t) {
    final unread = !r.read;
    return GestureDetector(
      onTap: () => _open(r),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: unread
              ? AppTheme.softAccent(context, AppTheme.lightGreen)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppTheme.cardBorder(context)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: AppTheme.cardDecoration(context, radius: AppRadius.md),
              child: Center(
                child: Text(_emoji(r.type),
                    style: const TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (unread)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsetsDirectional.only(end: 6),
                          decoration: const BoxDecoration(
                            color: AppTheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          r.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary(context),
                            decoration:
                                r.done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_typeLabel(r.type, t)}'
                    '${r.fieldName.isNotEmpty ? ' · ${r.fieldName}' : ''}',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary(context)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${t.t('reminder_due')}: ${_fmtDateTime(r.due)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: r.due.isBefore(now) && !r.done
                          ? AppTheme.red
                          : AppTheme.textSecondary(context),
                    ),
                  ),
                  if (r.note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      r.note,
                      style: TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary(context)),
                    ),
                  ],
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  tooltip: 'Done',
                  icon: Icon(
                    r.done
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: r.done ? AppTheme.primary : AppTheme.textHint(context),
                  ),
                  onPressed: () => _toggleDone(r),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      size: 18, color: AppTheme.textHint(context)),
                  onPressed: () => _delete(r),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _emoji(String type) {
    switch (type) {
      case 'irrigation':
        return '💧';
      case 'fertilizer':
        return '🌿';
      case 'spray':
        return '🧴';
      case 'harvest':
        return '🌾';
      case 'payment':
        return '💰';
      default:
        return '🔔';
    }
  }

  String _typeLabel(String type, AppStrings t) => t.t('type_$type');

  String _fmtDateTime(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour < 12 ? 'AM' : 'PM';
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} '
        '${d.year}, $h:$m $ampm';
  }
}
