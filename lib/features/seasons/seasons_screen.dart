import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/season_store.dart';

/// Seasons (Rabi, Kharif, Zaid) with a date range and a current selection.
///
/// The current season powers the season view on the dashboard and the
/// "Season" filter in Reports. Seasons are labels only — deleting one never
/// deletes a record.
class SeasonsScreen extends StatefulWidget {
  const SeasonsScreen({super.key});

  @override
  State<SeasonsScreen> createState() => _SeasonsScreenState();
}

class _SeasonsScreenState extends State<SeasonsScreen> {
  List<Season> _seasons = [];
  Season? _current;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seasons = await SeasonStore.load();
    final current = await SeasonStore.current();
    if (!mounted) return;
    setState(() {
      _seasons = seasons;
      _current = current;
      _loading = false;
    });
  }

  String _typeLabel(AppStrings t, String type) {
    switch (type) {
      case 'Rabi':
        return t.t('season_type_rabi');
      case 'Kharif':
        return t.t('season_type_kharif');
      case 'Zaid':
        return t.t('season_type_zaid');
      default:
        return t.t('season_type_custom');
    }
  }

  String _range(Season s) {
    final start = s.startDate.isEmpty ? '—' : s.startDate;
    final end = s.endDate.isEmpty ? '—' : s.endDate;
    return '$start — $end';
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addSuggested() async {
    final t = AppStrings.of(context);
    final suggestion = SeasonStore.currentSuggestion();
    final existing = _seasons.any((s) => s.name == suggestion.name);
    if (existing) {
      _snack(t.t('season_saved'));
      return;
    }
    await SeasonStore.add(
      name: suggestion.name,
      type: suggestion.type,
      startDate: suggestion.startDate,
      endDate: suggestion.endDate,
    );
    await _load();
    if (mounted) _snack(t.t('season_saved'));
  }

  Future<void> _openForm({Season? existing}) async {
    final t = AppStrings.of(context);
    final result = await showDialog<_SeasonFormResult>(
      context: context,
      builder: (_) => _SeasonFormDialog(
        t: t,
        initial: existing ?? SeasonStore.currentSuggestion(),
        isEditing: existing != null,
      ),
    );
    if (result == null) return;

    if (existing == null) {
      await SeasonStore.add(
        name: result.name,
        type: result.type,
        startDate: result.startDate,
        endDate: result.endDate,
      );
    } else {
      await SeasonStore.update(existing.copyWith(
        name: result.name,
        type: result.type,
        startDate: result.startDate,
        endDate: result.endDate,
      ));
    }
    await _load();
    if (mounted) _snack(t.t('season_saved'));
  }

  Future<void> _setCurrent(Season season) async {
    if (_current?.id == season.id) return;
    await SeasonStore.setCurrent(season.id);
    await _load();
    if (mounted) _snack(AppStrings.of(context).t('season_current_changed'));
  }

  Future<void> _delete(Season season) async {
    final t = AppStrings.of(context);
    final ok = await confirmDelete(
      context,
      title: t.t('season_delete_title'),
      message: t.t('season_delete_message'),
    );
    if (!ok) return;
    await SeasonStore.delete(season.id);
    await _load();
    if (mounted) _snack(t.t('season_deleted'));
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
        title: Text(t.t('seasons')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _summary(t),
                Expanded(
                  child: _seasons.isEmpty
                      ? _empty(t)
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: _seasons.length,
                          itemBuilder: (_, i) => _card(t, _seasons[i]),
                        ),
                ),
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

  Widget _summary(AppStrings t) {
    final current = _current;
    return Container(
      width: double.infinity,
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.softAccent(context, AppTheme.lightGreen),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(Icons.event_note_outlined,
                  color: AppTheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('season_current'),
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    current?.name ?? t.t('season_none'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    current == null
                        ? t.t('season_none_hint')
                        : '${_typeLabel(t, current.type)} · ${_range(current)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
            const Icon(Icons.grass_outlined, size: 31, color: AppTheme.primary),
            const SizedBox(height: 14),
            Text(
              t.t('season_none'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.t('season_none_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _addSuggested,
              icon: const Icon(Icons.add),
              label: Text(t.t('season_suggested')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(AppStrings t, Season season) {
    final isCurrent = _current?.id == season.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isCurrent
              ? AppTheme.primary
              : AppTheme.cardBorder(context),
          width: isCurrent ? 1.4 : 1,
        ),
      ),
      child: ListTile(
        onTap: () => _setCurrent(season),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        leading: Icon(
          isCurrent ? Icons.check_circle : Icons.event_outlined,
          color: isCurrent ? AppTheme.primary : AppTheme.textHint(context),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                season.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ),
            if (isCurrent) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context, AppTheme.lightGreen),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Text(
                  t.t('season_current_chip'),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${_typeLabel(t, season.type)} · ${_range(season)}',
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: Icon(Icons.more_vert,
              color: AppTheme.textSecondary(context)),
          onSelected: (value) {
            if (value == 'current') {
              _setCurrent(season);
            } else if (value == 'edit') {
              _openForm(existing: season);
            } else if (value == 'delete') {
              _delete(season);
            }
          },
          itemBuilder: (_) => [
            if (!isCurrent)
              PopupMenuItem(
                value: 'current',
                child: Text(t.t('season_set_current')),
              ),
            PopupMenuItem(
              value: 'edit',
              child: Text(t.t('common_edit')),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text(t.t('season_delete')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Values returned by the add/edit dialog.
class _SeasonFormResult {
  final String name;
  final String type;
  final String startDate;
  final String endDate;

  const _SeasonFormResult({
    required this.name,
    required this.type,
    required this.startDate,
    required this.endDate,
  });
}

class _SeasonFormDialog extends StatefulWidget {
  const _SeasonFormDialog({
    required this.t,
    required this.initial,
    required this.isEditing,
  });

  final AppStrings t;
  final Season initial;
  final bool isEditing;

  @override
  State<_SeasonFormDialog> createState() => _SeasonFormDialogState();
}

class _SeasonFormDialogState extends State<_SeasonFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late String _type;
  late DateTime? _start;
  late DateTime? _end;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial.name);
    _type = SeasonStore.types.contains(widget.initial.type)
        ? widget.initial.type
        : 'Custom';
    _start = widget.initial.start;
    _end = widget.initial.end;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final initial = (start ? _start : _end) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2010),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
      _error = null;
    });
  }

  void _save() {
    final t = widget.t;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final start = _start;
    final end = _end;
    if (start == null || end == null) {
      setState(() => _error = t.t('season_dates_required'));
      return;
    }
    if (end.isBefore(start)) {
      setState(() => _error = t.t('season_date_order'));
      return;
    }
    Navigator.pop(
      context,
      _SeasonFormResult(
        name: _name.text.trim(),
        type: _type,
        startDate: DateHelpers.format(start),
        endDate: DateHelpers.format(end),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return AlertDialog(
      title: Text(
        widget.isEditing ? t.t('season_edit') : t.t('season_add'),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: t.t('season_name'),
                  prefixIcon: const Icon(Icons.label_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? t.t('season_name_required')
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _type,
                decoration: InputDecoration(
                  labelText: t.t('season_type'),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: SeasonStore.types
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(_typeLabel(t, type)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? 'Custom'),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () => _pickDate(start: true),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: t.t('season_start_date'),
                    prefixIcon: const Icon(Icons.event_outlined),
                  ),
                  child: Text(
                    _start == null ? '—' : DateHelpers.format(_start!),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () => _pickDate(start: false),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: t.t('season_end_date'),
                    prefixIcon: const Icon(Icons.event_available_outlined),
                  ),
                  child: Text(
                    _end == null ? '—' : DateHelpers.format(_end!),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.red,
                  ),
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

  String _typeLabel(AppStrings t, String type) {
    switch (type) {
      case 'Rabi':
        return t.t('season_type_rabi');
      case 'Kharif':
        return t.t('season_type_kharif');
      case 'Zaid':
        return t.t('season_type_zaid');
      default:
        return t.t('season_type_custom');
    }
  }
}
