import 'package:flutter/material.dart';
import '../../app/app_theme.dart';
import '../../core/data/tips.dart';
import '../../core/localization/app_strings.dart';

/// Offline crop and farm advice: today's tip plus a filterable list of tips.
class TipsScreen extends StatefulWidget {
  const TipsScreen({super.key});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  String _category = 'all';

  String _catLabel(AppStrings t, String cat) => t.t('cat_$cat');

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final urdu = t.isUrdu;
    final todays = Tips.today();
    final tips = Tips.byCategory(_category);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('tips')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppTheme.softAccent(context, AppTheme.lightGreen),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, size: 18, color: AppTheme.amber),
                    const SizedBox(width: 8),
                    Text(
                      t.t('todays_tip'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  todays.titleFor(urdu),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSoftAccent(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  todays.bodyFor(urdu),
                  style: TextStyle(fontSize: 13, color: AppTheme.textPrimary(context)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in ['all', ...Tips.categories])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(_catLabel(t, cat)),
                      selected: cat == _category,
                      onSelected: (_) => setState(() => _category = cat),
                      selectedColor: AppTheme.primary,
                      backgroundColor: Theme.of(context).cardTheme.color,
                      side: BorderSide(
                        color: cat == _category
                            ? AppTheme.primary
                            : AppTheme.cardBorder(context),
                      ),
                      labelStyle: TextStyle(
                        color:
                            cat == _category ? Colors.white : AppTheme.textPrimary(context),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...tips.map((tip) => _tipCard(tip, urdu, t)),
        ],
      ),
    );
  }

  Widget _tipCard(FarmTip tip, bool urdu, AppStrings t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppTheme.cardBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tip.titleFor(urdu),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.softAccent(context, AppTheme.lightGreen),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Text(
                  t.t('cat_${tip.category}'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSoftAccent(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tip.bodyFor(urdu),
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
