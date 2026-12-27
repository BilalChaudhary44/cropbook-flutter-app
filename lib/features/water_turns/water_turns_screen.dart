import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/water_turn_store.dart';

/// Water turns (warabandi): a simple plan of which field gets water, from where
/// and when. Turns are plans only — marking one done or missed never changes an
/// irrigation record.
class WaterTurnsScreen extends StatefulWidget {
  const WaterTurnsScreen({super.key});

  @override
  State<WaterTurnsScreen> createState() => _WaterTurnsScreenState();
}

class _WaterTurnsScreenState extends State<WaterTurnsScreen> {
  List<WaterTurn> _turns = [];
  List<WaterTurn> _upcoming = [];
  List<Map<String, dynamic>> _fields = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final turns = await WaterTurnStore.load();
    final upcoming = await WaterTurnStore.upcoming();
    final fields = await FieldStore.loadFields();
    if (!mounted) return;
    setState(() {
      _turns = turns;
      _upcoming = upcoming;
      _fields = fields;
      _loading = false;
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _sourceLabel(AppStrings t, String source) {
    switch (source) {
      case 'Canal':
        return t.t('water_turn_source_canal');
      case 'Tubewell':
        return t.t('water_turn_source_tubewell');
      case 'Rain':
        return t.t('water_turn_source_rain');
      default:
        return source;
    }
  }

  String _statusLabel(AppStrings t, String status) {
    switch (status) {
      case 'Done':
        return t.t('water_turn_done');
      case 'Missed':
        return t.t('water_turn_missed');
      default:
        return t.t('water_turn_scheduled');
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Done':
        return AppTheme.primary;
      case 'Missed':
        return AppTheme.red;
      default:
        return AppTheme.amber;
    }
  }

  Future<void> _openForm({WaterTurn? existing}) async {
    if (_fields.isEmpty) {
      _snack(AppStrings.of(context).t('water_turn_no_field'));
      return;
    }
    final t = AppStrings.of(context);
    final result = await showDialog<_WaterTurnFormResult>(
      context: context,
      builder: (_) => _WaterTurnFormDialog(
        t: t,
        fields: _fields,
        initial: existing,
        isEditing: existing != null,
      ),
    );
    if (result == null) return;

    if (existing == null) {
      await WaterTurnStore.add(
        fieldId: result.fieldId,
        fieldName: result.fieldName,
        source: result.source,
        date: result.date,
        startTime: result.startTime,
        hours: result.hours,
        note: result.note,
      );
    } else {
      await WaterTurnStore.update(existing.copyWith(
        fieldId: result.fieldId,
        fieldName: result.fieldName,
        source: result.source,
        date: result.date,
        startTime: result.startTime,
        hours: result.hours,
        note: result.note,
      ));
    }
    await _load();
    if (mounted) _snack(t.t('water_turn_saved'));
  }

  Future<void> _setStatus(WaterTurn turn, String status) async {
    await WaterTurnStore.setStatus(turn.id, status);
    await _load();
    if (mounted) _snack(AppStrings.of(context).t('water_turn_status_changed'));
  }

  Future<void> _delete(WaterTurn turn) async {
    final t = AppStrings.of(context);
    final ok = await confirmDelete(
      context,
      title: t.t('water_turn_delete_title'),
      message: t.t('water_turn_delete_message'),
    );
    if (!ok) return;
    await WaterTurnStore.delete(turn.id);
    await _load();
    if (mounted) _snack(t.t('water_turn_deleted'));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('water_turns')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _turns.isEmpty
              ? _empty(t)
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (_upcoming.isNotEmpty) ...[
                      _sectionTitle(t, t.t('water_turn_upcoming')),
                      ..._upcoming.map((turn) => _card(t, turn)),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    _sectionTitle(t, t.t('water_turn_all')),
                    ..._turns.map((turn) => _card(t, turn)),
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _sectionTitle(AppStrings t, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }

  Widget _empty(AppStrings t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.water_drop_outlined, size: 31, color: AppTheme.blue),
            const SizedBox(height: 14),
            Text(
              t.t('water_turn_none'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.t('water_turn_none_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: Text(t.t('water_turn_add')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(AppStrings t, WaterTurn turn) {
    final color = _statusColor(turn.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: ListTile(
        onTap: () => _openForm(existing: turn),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        leading: Icon(
          turn.isDone
              ? Icons.check_circle
              : turn.isMissed
                  ? Icons.cancel_outlined
                  : Icons.water_drop_outlined,
          color: color,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                turn.fieldName.isEmpty ? '—' : turn.fieldName,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Text(
                _statusLabel(t, turn.status),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${_sourceLabel(t, turn.source)} · ${turn.date} · ${turn.startTime}'
          '${turn.hours > 0 ? ' · ${turn.hours.toStringAsFixed(turn.hours == turn.hours.roundToDouble() ? 0 : 1)}h' : ''}',
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: AppTheme.textSecondary(context)),
          onSelected: (value) {
            if (value == 'done') {
              _setStatus(turn, 'Done');
            } else if (value == 'missed') {
              _setStatus(turn, 'Missed');
            } else if (value == 'scheduled') {
              _setStatus(turn, 'Scheduled');
            } else if (value == 'edit') {
              _openForm(existing: turn);
            } else if (value == 'delete') {
              _delete(turn);
            }
          },
          itemBuilder: (_) => [
            if (!turn.isDone)
              PopupMenuItem(
                value: 'done',
                child: Text(t.t('water_turn_mark_done')),
              ),
            if (!turn.isMissed)
              PopupMenuItem(
                value: 'missed',
                child: Text(t.t('water_turn_mark_missed')),
              ),
            if (!turn.isScheduled)
              PopupMenuItem(
                value: 'scheduled',
                child: Text(t.t('water_turn_scheduled')),
              ),
            PopupMenuItem(
              value: 'edit',
              child: Text(t.t('common_edit')),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text(t.t('water_turn_delete')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Values returned by the add/edit dialog.
class _WaterTurnFormResult {
  final String fieldId;
  final String fieldName;
  final String source;
  final String date;
  final String startTime;
  final double hours;
  final String note;

  const _WaterTurnFormResult({
    required this.fieldId,
    required this.fieldName,
    required this.source,
    required this.date,
    required this.startTime,
    required this.hours,
    required this.note,
  });
}

class _WaterTurnFormDialog extends StatefulWidget {
  const _WaterTurnFormDialog({
    required this.t,
    required this.fields,
    required this.initial,
    required this.isEditing,
  });

  final AppStrings t;
  final List<Map<String, dynamic>> fields;
  final WaterTurn? initial;
  final bool isEditing;

  @override
  State<_WaterTurnFormDialog> createState() => _WaterTurnFormDialogState();
}

class _WaterTurnFormDialogState extends State<_WaterTurnFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _hoursController = TextEditingController();
  final _noteController = TextEditingController();

  String? _fieldId;
  String _source = 'Canal';
  DateTime _date = DateTime.now();
  TimeOfDay _time = const TimeOfDay(hour: 6, minute: 0);
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _fieldId = initial.fieldId;
      _source = WaterTurnStore.sources.contains(initial.source)
          ? initial.source
          : 'Canal';
      _date = initial.day ?? DateTime.now();
      _time = _parseTime(initial.startTime) ?? const TimeOfDay(hour: 6, minute: 0);
      if (initial.hours > 0) {
        _hoursController.text =
            initial.hours.toStringAsFixed(initial.hours == initial.hours.roundToDouble() ? 0 : 1);
      }
      _noteController.text = initial.note;
    } else {
      _fieldId = widget.fields.isNotEmpty
          ? (widget.fields.first['id'] ?? '').toString()
          : null;
    }
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String raw) {
    final match =
        RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(raw.trim());
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? 0;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final period = match.group(3);
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return TimeOfDay(hour: hour % 24, minute: minute);
  }

  String get _dateString => DateHelpers.format(_date);

  String get _timeString {
    final h = _time.hourOfPeriod == 0 ? 12 : _time.hourOfPeriod;
    final m = _time.minute.toString().padLeft(2, '0');
    final period = _time.period == DayPeriod.am ? 'AM' : 'PM';
    return '${h.toString().padLeft(2, '0')}:$m $period';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2010),
      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    final t = widget.t;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_fieldId == null || _fieldId!.isEmpty) {
      setState(() => _error = t.t('water_turn_field_required'));
      return;
    }
    final field = widget.fields.firstWhere(
      (f) => (f['id'] ?? '').toString() == _fieldId,
      orElse: () => widget.fields.first,
    );
    Navigator.pop(
      context,
      _WaterTurnFormResult(
        fieldId: _fieldId!,
        fieldName: (field['name'] ?? '').toString(),
        source: _source,
        date: _dateString,
        startTime: _timeString,
        hours: double.tryParse(_hoursController.text.trim()) ?? 0,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return AlertDialog(
      title: Text(
        widget.isEditing ? t.t('water_turn_edit') : t.t('water_turn_add'),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _fieldId,
                decoration: InputDecoration(
                  labelText: t.t('water_turn_field'),
                  prefixIcon: const Icon(Icons.grass_outlined),
                ),
                items: widget.fields
                    .map((f) => DropdownMenuItem(
                          value: (f['id'] ?? '').toString(),
                          child: Text((f['name'] ?? '').toString()),
                        ))
                    .toList(),
                onChanged: (v) => setState(() {
                  _fieldId = v;
                  _error = null;
                }),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _source,
                decoration: InputDecoration(
                  labelText: t.t('water_turn_source'),
                  prefixIcon: const Icon(Icons.water_outlined),
                ),
                items: WaterTurnStore.sources
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(_sourceLabel(t, s)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _source = v ?? 'Canal'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      child: InputDecorator(
                        decoration:
                            InputDecoration(labelText: t.t('water_turn_date')),
                        child: Text(_dateString),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      child: InputDecorator(
                        decoration:
                            InputDecoration(labelText: t.t('water_turn_time')),
                        child: Text(_timeString),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _hoursController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: t.t('water_turn_hours'),
                  prefixIcon: const Icon(Icons.timer_outlined),
                  hintText: '4',
                ),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) return t.t('water_turn_hours_required');
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: t.t('water_turn_note'),
                  prefixIcon: const Icon(Icons.notes_outlined),
                  hintText: t.t('water_turn_note_hint'),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: AppTheme.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.t('common_cancel')),
        ),
        TextButton(
          onPressed: _save,
          child: Text(t.t('common_save')),
        ),
      ],
    );
  }

  String _sourceLabel(AppStrings t, String source) {
    switch (source) {
      case 'Canal':
        return t.t('water_turn_source_canal');
      case 'Tubewell':
        return t.t('water_turn_source_tubewell');
      case 'Rain':
        return t.t('water_turn_source_rain');
      default:
        return source;
    }
  }
}
