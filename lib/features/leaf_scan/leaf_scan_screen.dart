import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_theme.dart';
import '../../core/data/leaf_diseases.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/photo_store.dart';
import '../../core/utils/scan_store.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';

/// Home of the AI Leaf Scan module: take or choose a leaf photo, then hand it
/// to the on-device analyser. Recent results are shown below.
class LeafScanScreen extends StatefulWidget {
  const LeafScanScreen({super.key});

  @override
  State<LeafScanScreen> createState() => _LeafScanScreenState();
}

class _LeafScanScreenState extends State<LeafScanScreen> {
  List<ScanRecord> _scans = [];
  bool _loading = true;
  bool _busy = false;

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

  Future<void> _scan(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final path = await PhotoStore.pickAndSave(prefix: 'leaf', source: source);
      if (!mounted) return;
      if (path == null) {
        setState(() => _busy = false);
        return;
      }
      await context.push('/leaf-scan/result', extra: path);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openRecord(ScanRecord record) {
    context.push('/leaf-scan/result', extra: record);
  }

  int get _problemCount => _scans
      .where((s) =>
          s.diseaseKey != 'healthy' &&
          s.diseaseKey != 'unknown' &&
          s.diseaseKey != 'not_a_leaf')
      .length;

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(t.t('leaf_scan'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _heroCard(t),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _primaryScan(
                        icon: Icons.camera_alt_outlined,
                        label: t.t('take_photo'),
                        onTap: () => _scan(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _secondaryScan(
                        icon: Icons.photo_library_outlined,
                        label: t.t('choose_from_gallery'),
                        onTap: () => _scan(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                if (_scans.isNotEmpty) _statsRow(t),
                if (_scans.isNotEmpty) const SizedBox(height: AppSpacing.xl),
                SectionHeader(
                  title: t.t('recent_scans'),
                  action: _scans.isNotEmpty
                      ? TextButton(
                          onPressed: () async {
                            await context.push('/leaf-scan/history');
                            _load();
                          },
                          child: Text(t.t('view_all')),
                        )
                      : null,
                ),
                if (_scans.isEmpty)
                  _empty(t)
                else
                  for (final record in _scans.take(3)) _scanTile(record, t),
              ],
            ),
    );
  }

  Widget _heroCard(AppStrings t) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.primary, AppTheme.darkGreen],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.eco, color: Colors.white, size: 26),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    t.t('leaf_scan'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: Text(
                    t.t('offline_scan_badge'),
                    style: const TextStyle(fontSize: 10, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              t.t('leaf_scan_hint'),
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      );

  Widget _statsRow(AppStrings t) => Row(
        children: [
          Expanded(
            child: _statCard(
              value: '${_scans.length}',
              label: t.t('total_scans'),
              color: AppTheme.blue,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _statCard(
              value: '$_problemCount',
              label: t.t('diseased_scans'),
              color: AppTheme.amber,
            ),
          ),
        ],
      );

  Widget _statCard({
    required String value,
    required String label,
    required Color color,
  }) =>
      Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      );

  Widget _primaryScan({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _secondaryScan({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          decoration: AppTheme.cardDecoration(context, radius: AppTheme.radius),
          child: Column(
            children: [
              Icon(icon, color: AppTheme.primary, size: 26),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _empty(AppStrings t) => EmptyState(
        icon: Icons.local_florist_outlined,
        title: t.t('no_scans'),
        message: t.t('no_scans_hint'),
      );

  Widget _scanTile(ScanRecord record, AppStrings t) {
    final disease = LeafDiseases.byKey(record.diseaseKey);
    return GestureDetector(
      onTap: () => _openRecord(record),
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
                  const SizedBox(height: 2),
                  Text(
                    '${(record.confidence * 100).round()}% · '
                    '${_dateLabel(record.date)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppTheme.textHint(context)),
          ],
        ),
      ),
    );
  }

  Widget _thumb(String path) => Container(
        width: 48,
        height: 48,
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
