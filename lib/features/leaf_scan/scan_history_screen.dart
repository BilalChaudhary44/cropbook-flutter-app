import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/data/leaf_diseases.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/photo_store.dart';
import '../../core/utils/scan_store.dart';
import '../../core/widgets/empty_state.dart';

/// Full list of the farmer's past leaf scans, newest first.
class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  List<ScanRecord> _scans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final scans = await ScanStore.sorted();
    if (!mounted) return;
    setState(() {
      _scans = scans;
      _loading = false;
    });
  }

  Future<void> _delete(ScanRecord record, AppStrings t) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_scan'),
      message: t.t('delete_scan_message'),
    );
    if (!ok) return;
    await PhotoStore.delete(record.imagePath);
    await ScanStore.delete(record.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(t.t('scan_history'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _scans.isEmpty
              ? _empty(t)
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: _scans.length,
                  itemBuilder: (_, i) => _tile(_scans[i], t),
                ),
    );
  }

  Widget _empty(AppStrings t) => EmptyState(
        icon: Icons.local_florist_outlined,
        title: t.t('no_scans'),
        message: t.t('no_scans_hint'),
      );

  Widget _tile(ScanRecord record, AppStrings t) {
    final disease = LeafDiseases.byKey(record.diseaseKey);
    final color = _severityColor(record.severity);
    return GestureDetector(
      onLongPress: () => _delete(record, t),
      onTap: () async {
        await context.push('/leaf-scan/result', extra: record);
        _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
        child: Row(
          children: [
            _thumb(record.imagePath),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    disease.name(t.isUrdu),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  if (record.label.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      _prettyLabel(record.label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    '${t.t('scanned_on')} ${_dateLabel(record.date)}'
                    '${record.fieldName.isEmpty ? '' : ' · ${record.fieldName}'}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  if (record.note.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      record.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textHint(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${(record.confidence * 100).round()}%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: Text(
                    _severityLabel(record.severity, t),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb(String path) => Container(
        width: 56,
        height: 56,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppTheme.softAccent(context, AppTheme.lightGreen),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: path.isEmpty
            ? Icon(Icons.local_florist_outlined,
                color: AppTheme.onSoftAccent(context))
            : Image(
                image: CloudImageStore.provider(path),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.local_florist_outlined,
                  color: AppTheme.onSoftAccent(context),
                ),
              ),
      );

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

  String _dateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _prettyLabel(String label) {
    if (label.isEmpty) return label;
    return label
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
