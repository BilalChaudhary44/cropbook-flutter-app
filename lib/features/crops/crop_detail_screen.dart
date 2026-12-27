import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/data/crop_data.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/field_store.dart';

/// Detail page for one crop from the offline library.
class CropDetailScreen extends StatefulWidget {
  final String cropName;

  const CropDetailScreen({super.key, required this.cropName});

  @override
  State<CropDetailScreen> createState() => _CropDetailScreenState();
}

class _CropDetailScreenState extends State<CropDetailScreen> {
  List<Map<String, dynamic>> _myFields = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fields = await FieldStore.loadFields();
    final match = fields
        .where((f) =>
            (f['crop'] ?? '').toString().toLowerCase() ==
            widget.cropName.toLowerCase())
        .toList();
    if (!mounted) return;
    setState(() => _myFields = match);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final crop = CropLibrary.byName(widget.cropName);
    if (crop == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(child: Text('Crop not found')),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(crop.localizedName(t.isUrdu)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _header(crop, t),
          const SizedBox(height: AppSpacing.lg),
          _section(t.t('season'), crop.season),
          _section(t.t('sowing_window'), crop.sowing),
          _section(t.t('harvest_window'), crop.harvest),
          _section(t.t('duration'),
              '${crop.durationDays} ${t.t('days')}'),
          _section(
            t.t('seed_rate'),
            '${crop.seedRatePerAcre} ${crop.seedRateUnit} / ${t.t('acre')}',
          ),
          _section(t.t('expected_yield'),
              '${crop.yieldMaundPerAcre} ${t.t('maund')} / ${t.t('acre')}'),
          _section(t.t('fertilizer'), crop.fertilizer),
          _section(t.t('common_pests'), crop.pests),
          _section(t.t('agronomy_note'), crop.note),
          const SizedBox(height: AppSpacing.xl),
          Text(
            t.t('my_fields_growing'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 10),
          if (_myFields.isEmpty)
            Text(
              t.t('no_fields_crop'),
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            )
          else
            ..._myFields.map((f) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      side: BorderSide(color: AppTheme.cardBorder(context)),
                    ),
                    tileColor: Theme.of(context).cardColor,
                    leading: const Icon(Icons.grass_outlined, size: 18, color: AppTheme.primary),
                    title: Text(
                      (f['name'] ?? 'Field').toString(),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    subtitle: Text('${f['area']} ${f['unit']}'),
                    trailing:
                        Icon(Icons.chevron_right, color: AppTheme.textHint(context)),
                    onTap: () =>
                        context.push('/fields/${f['id'] ?? ''}'),
                  ),
                )),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _header(CropInfo crop, AppStrings t) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          const Icon(Icons.eco_outlined, size: 22, color: AppTheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  crop.localizedName(t.isUrdu),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (t.isUrdu && crop.nameUr.isNotEmpty)
                  Text(
                    crop.name,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 14, color: AppTheme.textPrimary(context)),
          ),
        ],
      ),
    );
  }
}
