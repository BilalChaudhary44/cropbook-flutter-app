import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/data/crop_data.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';

/// A simple month-by-month view of what is typically sown and harvested, plus
/// the farmer's own field dates for the chosen month.
class CropCalendarScreen extends StatefulWidget {
  const CropCalendarScreen({super.key});

  @override
  State<CropCalendarScreen> createState() => _CropCalendarScreenState();
}

class _CropCalendarScreenState extends State<CropCalendarScreen> {
  int _month = DateTime.now().month; // 1..12
  List<Map<String, dynamic>> _fields = [];
  bool _loading = true;

  static const _months = DateHelpers.monthNames;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fields = await FieldStore.loadFields();
    if (!mounted) return;
    setState(() {
      _fields = fields;
      _loading = false;
    });
  }

  /// True when the short month name appears in a sowing/harvest window string
  /// such as "Nov – Dec" or "Feb – Mar / Jul – Aug".
  bool _windowHasMonth(String window, String month) =>
      window.toLowerCase().contains(month.toLowerCase());

  bool _monthMatches(String dateStr, int month) {
    final d = DateHelpers.parse(dateStr);
    return d != null && d.month == month;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final monthName = _months[_month - 1];

    final sown = CropLibrary.all
        .where((c) => _windowHasMonth(c.sowing, monthName))
        .toList();
    final harvested = CropLibrary.all
        .where((c) => _windowHasMonth(c.harvest, monthName))
        .toList();

    final mySowing = _fields
        .where((f) => _monthMatches((f['sowingDate'] ?? '').toString(), _month))
        .toList();
    final myHarvest = _fields
        .where((f) =>
            _monthMatches((f['expectedHarvest'] ?? '').toString(), _month))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('crop_calendar')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                SizedBox(
                  height: 48,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _months.length,
                    itemBuilder: (_, i) {
                      final selected = (i + 1) == _month;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 6),
                        child: ChoiceChip(
                          label: Text(_months[i]),
                          selected: selected,
                          onSelected: (_) => setState(() => _month = i + 1),
                          selectedColor: AppTheme.primary,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppTheme.textPrimary(context),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      if (mySowing.isNotEmpty || myHarvest.isNotEmpty)
                        _myFieldsSection(t, mySowing, myHarvest),
                      _cropSection(t.t('sowing_month'), sown, t, true),
                      const SizedBox(height: AppSpacing.lg),
                      _cropSection(t.t('harvest_month'), harvested, t, false),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _myFieldsSection(
    AppStrings t,
    List<Map<String, dynamic>> mySowing,
    List<Map<String, dynamic>> myHarvest,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.softAccent(context, AppTheme.lightGreen),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.t('my_schedule'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 10),
          ...mySowing.map((f) => _fieldLine(
                '🌱',
                '${t.t('sowing')}: ${f['name']} · ${f['crop']} · '
                    '${f['sowingDate']}',
                f,
              )),
          ...myHarvest.map((f) => _fieldLine(
                '🌾',
                '${t.t('harvest')}: ${f['name']} · ${f['crop']} · '
                    '${f['expectedHarvest']}',
                f,
              )),
        ],
      ),
    );
  }

  Widget _fieldLine(String emoji, String text, Map<String, dynamic> field) {
    return InkWell(
      onTap: () => context.push('/fields/${field['id'] ?? ''}'),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 13, color: AppTheme.textPrimary(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cropSection(
    String title,
    List<CropInfo> crops,
    AppStrings t,
    bool sowing,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 10),
        if (crops.isEmpty)
          Text(
            t.t('nothing_this_month'),
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
          )
        else
          ...crops.map((c) => InkWell(
                onTap: () =>
                    context.push('/crops/${Uri.encodeComponent(c.name)}'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: AppTheme.cardDecoration(context, radius: AppRadius.md),
                  child: Row(
                    children: [
                      Text(sowing ? '🌱' : '🌾',
                          style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          c.localizedName(t.isUrdu),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      Text(
                        sowing ? c.sowing : c.harvest,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}
