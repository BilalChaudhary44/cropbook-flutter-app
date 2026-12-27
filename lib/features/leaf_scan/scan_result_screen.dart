import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/data/leaf_diseases.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/leaf_analyzer.dart';
import '../../core/utils/leaf_model.dart';
import '../../core/utils/scan_store.dart';

/// Shows the diagnosis for a leaf photo.
///
/// Opened either with a fresh [imagePath] (the photo is analysed on the spot)
/// or with a saved [record] from the history list.
class ScanResultScreen extends StatefulWidget {
  final String? imagePath;
  final ScanRecord? record;

  const ScanResultScreen({super.key, this.imagePath, this.record});

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  LeafDiagnosis? _diag;
  bool _loading = true;
  bool _saved = false;

  String _field = '';
  final _noteController = TextEditingController();
  List<Map<String, dynamic>> _fields = [];

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    if (record != null) {
      _diag = LeafDiagnosis(
        key: record.diseaseKey,
        confidence: record.confidence,
        severity: record.severity,
        label: record.label,
      );
      _saved = true;
      _field = record.fieldName;
      _noteController.text = record.note;
      _loading = false;
    } else {
      _analyze();
    }
    _loadFields();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadFields() async {
    final fields = await FieldStore.loadFields();
    if (!mounted) return;
    setState(() => _fields = fields);
  }

  Future<void> _analyze() async {
    setState(() => _loading = true);
    final path = widget.imagePath;
    LeafDiagnosis diag = const LeafDiagnosis(
      key: 'unknown',
      confidence: 0,
      severity: 'none',
    );
    if (path != null && path.isNotEmpty) {
      try {
        await TfliteLeafModel.enable();
      } catch (_) {
        // No bundled model — the offline engine is used.
      }
      diag = await LeafAnalyzer.analyzeFile(path);
    }
    if (!mounted) return;
    setState(() {
      _diag = diag;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final diag = _diag;
    final path = _imagePath;
    if (diag == null || path == null) return;
    await ScanStore.add(
      imagePath: path,
      diseaseKey: diag.key,
      confidence: diag.confidence,
      severity: diag.severity,
      fieldName: _field,
      note: _noteController.text,
      label: diag.label,
    );
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).t('scan_saved'))),
    );
  }

  String? get _imagePath {
    final p = widget.imagePath ?? widget.record?.imagePath;
    if (p == null || p.isEmpty) return null;
    return p;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final diag = _diag;
    final disease = LeafDiseases.byKey(diag?.key ?? 'unknown');

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('scan_result')),
        actions: [
          if (diag != null && !_loading)
            IconButton(
              tooltip: t.t('share_result'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _share(disease.name(t.isUrdu)),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _imageCard(),
          const SizedBox(height: AppSpacing.lg),
          if (_loading)
            _analyzing(t)
          else if (diag != null) ...[
            _diagnosisCard(disease.name(t.isUrdu), t),
            const SizedBox(height: 14),
            _textCard(t.t('what_it_is'), disease.description(t.isUrdu)),
            const SizedBox(height: 14),
            _treatmentCard(disease.treatment(t.isUrdu), t),
            const SizedBox(height: 14),
            if (!_saved) _entryCard(t) else _savedCard(t),
            const SizedBox(height: 14),
            _actions(t),
            const SizedBox(height: 14),
            Text(
              t.t('scan_disclaimer'),
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: AppTheme.textHint(context),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ],
      ),
    );
  }

  Widget _imageCard() {
    final path = _imagePath;
    return Container(
      height: 240,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
      child: path == null
          ? _imagePlaceholder()
          : Image(
               image: CloudImageStore.provider(path),
               fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _imagePlaceholder(),
            ),
    );
  }

  Widget _imagePlaceholder() => Center(
        child: Icon(
          Icons.local_florist_outlined,
          size: 56,
          color: AppTheme.textHint(context),
        ),
      );

  Widget _analyzing(AppStrings t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text(
              t.t('analyzing_leaf'),
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      );

  Widget _diagnosisCard(String name, AppStrings t) {
    final diag = _diag!;
    final color = _severityColor(diag.severity);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context, AppTheme.lightGreen),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  diag.key == 'healthy'
                      ? Icons.check_circle_outline
                      : Icons.warning_amber_outlined,
                  color: diag.key == 'healthy' ? AppTheme.primary : color,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Text(
                  _severityLabel(diag.severity, t),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (diag.label.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              t.t('detected_as'),
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary(context),
              ),
            ),
            Text(
              _prettyLabel(diag.label),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
          if (diag.confidence > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Text(
                  t.t('confidence'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const Spacer(),
                Text(
                  '${(diag.confidence * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: diag.confidence,
                minHeight: 8,
                backgroundColor: AppTheme.cardBorder(context),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _textCard(String title, String body) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      );

  Widget _treatmentCard(List<String> steps, AppStrings t) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.t('what_to_do'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            for (final step in steps)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsetsDirectional.only(top: 5, end: 8),
                      child: Icon(
                        Icons.circle,
                        size: 6,
                        color: AppTheme.primary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        step,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  Widget _entryCard(AppStrings t) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _field.isEmpty ? null : _field,
              decoration: InputDecoration(
                labelText: t.t('linked_field'),
                prefixIcon: const Icon(Icons.landscape_outlined),
              ),
              items: [
                DropdownMenuItem<String>(
                  value: '',
                  child: Text(t.t('no_field')),
                ),
                for (final name in FieldStore.uniqueFieldNames(_fields))
                  DropdownMenuItem<String>(
                    value: name,
                    child: Text(name),
                  ),
              ],
              onChanged: (v) => setState(() => _field = v ?? ''),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _noteController,
              maxLines: 2,
              decoration: InputDecoration(labelText: t.t('scan_note')),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(t.t('save_to_history')),
              ),
            ),
          ],
        ),
      );

  Widget _savedCard(AppStrings t) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppTheme.softAccent(context, AppTheme.lightGreen),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle,
                color: AppTheme.onSoftAccent(context), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                t.t('scan_saved'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSoftAccent(context),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _actions(AppStrings t) => Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: Text(t.t('scan_again')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _addReminder,
              icon: const Icon(Icons.notifications_active_outlined, size: 18),
              label: Text(t.t('add_spray_reminder')),
            ),
          ),
        ],
      );

  void _addReminder() {
    final t = AppStrings.of(context);
    final diag = _diag;
    final disease = LeafDiseases.byKey(diag?.key ?? 'unknown');
    final title = '${t.t('type_spray')}: ${disease.name(t.isUrdu)}';
    context
        .push('/reminders/add?title=${Uri.encodeComponent(title)}&type=spray');
  }

  void _share(String diseaseName) {
    final t = AppStrings.of(context);
    final diag = _diag;
    if (diag == null) return;
    final detail = diag.label.isEmpty
        ? diseaseName
        : '${_prettyLabel(diag.label)} ($diseaseName)';
    final text = '${t.t('disease')}: $detail '
        '(${(diag.confidence * 100).round()}%)';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('scan_copied'))),
    );
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'high':
        return AppTheme.red;
      case 'moderate':
        return AppTheme.amber;
      case 'low':
        return AppTheme.blue;
      default:
        return AppTheme.primary;
    }
  }

  String _severityLabel(String severity, AppStrings t) {
    switch (severity) {
      case 'high':
        return t.t('sev_high');
      case 'moderate':
        return t.t('sev_moderate');
      case 'low':
        return t.t('sev_low');
      default:
        return t.t('sev_none');
    }
  }

  String _prettyLabel(String label) {
    if (label.isEmpty) return label;
    return label
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
