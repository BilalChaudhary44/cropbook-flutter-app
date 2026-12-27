import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/farm_calculators.dart';
import '../../core/utils/units.dart';

/// Six offline farm calculators: seed, fertilizer, diesel/irrigation,
/// break-even, batai share and a unit converter.
///
/// Everything is pure maths on the phone — no storage, no network. Numbers
/// update live as the farmer types.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Seed
  final _seedArea = TextEditingController(text: '1');
  final _seedRate = TextEditingController(text: '50');
  final _seedBagKg = TextEditingController(text: '50');
  final _seedPrice = TextEditingController(text: '5000');

  // Fertilizer
  final _fertArea = TextEditingController(text: '1');
  final _fertBagsPerAcre = TextEditingController(text: '1');
  final _fertPrice = TextEditingController(text: '4000');

  // Diesel / irrigation
  final _dieselHours = TextEditingController(text: '1');
  final _dieselLph = TextEditingController(text: '3');
  final _dieselPrice = TextEditingController(text: '280');

  // Break-even
  final _beCost = TextEditingController();
  final _beArea = TextEditingController(text: '1');
  final _bePrice = TextEditingController(text: '7000');
  final _beYield = TextEditingController(text: '60');

  // Batai
  final _bataiYield = TextEditingController(text: '100');
  final _bataiShare = TextEditingController(text: '50');
  final _bataiPrice = TextEditingController(text: '7000');

  // Unit converter
  final _convValue = TextEditingController(text: '1');
  String _convFrom = 'acre';
  String _convTo = 'kanal';
  final _yieldValue = TextEditingController(text: '1000');
  String _yieldUnit = 'kg';
  String _convFromSeed = 'acre';

  static const List<String> _areaUnits = ['acre', 'kanal', 'marla', 'hectare'];
  static const List<String> _yieldUnits = ['kg', 'maund', 'ton'];

  @override
  void initState() {
    super.initState();
    for (final c in [
      _seedArea, _seedRate, _seedBagKg, _seedPrice,
      _fertArea, _fertBagsPerAcre, _fertPrice,
      _dieselHours, _dieselLph, _dieselPrice,
      _beCost, _beArea, _bePrice, _beYield,
      _bataiYield, _bataiShare, _bataiPrice,
      _convValue, _yieldValue,
    ]) {
      c.addListener(_onChanged);
    }
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    for (final c in [
      _seedArea, _seedRate, _seedBagKg, _seedPrice,
      _fertArea, _fertBagsPerAcre, _fertPrice,
      _dieselHours, _dieselLph, _dieselPrice,
      _beCost, _beArea, _bePrice, _beYield,
      _bataiYield, _bataiShare, _bataiPrice,
      _convValue, _yieldValue,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  String _num(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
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
        title: Text(t.t('calc_title')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _card(t.t('calc_seed_title'), '🌱', [
              _row([
                _field(_seedArea, t.t('area')),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _areaDropdown(_convFromSeed),
                ),
              ]),
              _field(_seedRate, t.t('calc_seed_rate')),
              _row([
                _field(_seedBagKg, t.t('calc_bag_kg')),
                _field(_seedPrice, t.t('calc_price_per_bag'), prefix: 'Rs '),
              ]),
              _result(
                t,
                '${t.t('calc_seed_needed')}: ${_num(FarmCalculators.seedNeededKg(
                  areaAcres: Units.toAcres(_d(_seedArea), _convFromSeed),
                  kgPerAcre: _d(_seedRate),
                ))} kg',
              ),
              _result(
                t,
                '${t.t('calc_seed_bags')}: ${_num(FarmCalculators.seedBags(
                  areaAcres: Units.toAcres(_d(_seedArea), _convFromSeed),
                  kgPerAcre: _d(_seedRate),
                  kgPerBag: _d(_seedBagKg) <= 0 ? 50 : _d(_seedBagKg),
                ))}',
              ),
              _result(
                t,
                '${t.t('calc_seed_cost')}: ${CurrencyHelper.formatPkr(FarmCalculators.seedCost(
                  areaAcres: Units.toAcres(_d(_seedArea), _convFromSeed),
                  kgPerAcre: _d(_seedRate),
                  kgPerBag: _d(_seedBagKg) <= 0 ? 50 : _d(_seedBagKg),
                  pricePerBag: _d(_seedPrice),
                ))}',
                strong: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            _card(t.t('calc_fert_title'), '🧪', [
              _field(_fertArea, t.t('area')),
              _row([
                _field(_fertBagsPerAcre, t.t('calc_bags_per_acre')),
                _field(_fertPrice, t.t('calc_price_per_bag'), prefix: 'Rs '),
              ]),
              _result(
                t,
                '${t.t('calc_fert_bags')}: ${_num(FarmCalculators.fertilizerBags(
                  areaAcres: _d(_fertArea),
                  bagsPerAcre: _d(_fertBagsPerAcre),
                ))}',
              ),
              _result(
                t,
                '${t.t('calc_fert_nitrogen')}: ${_num(FarmCalculators.nitrogenFromUrea(
                  _d(_fertBagsPerAcre) * _d(_fertArea),
                ))} kg',
              ),
              _result(
                t,
                '${t.t('calc_fert_cost')}: ${CurrencyHelper.formatPkr(FarmCalculators.fertilizerCost(
                  areaAcres: _d(_fertArea),
                  bagsPerAcre: _d(_fertBagsPerAcre),
                  pricePerBag: _d(_fertPrice),
                ))}',
                strong: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            _card(t.t('calc_diesel_title'), '⛽', [
              _row([
                _field(_dieselHours, t.t('calc_hours')),
                _field(_dieselLph, t.t('calc_litres_per_hour')),
              ]),
              _field(_dieselPrice, t.t('calc_diesel_price'), prefix: 'Rs '),
              _result(
                t,
                '${t.t('calc_turn_cost')}: ${CurrencyHelper.formatPkr(FarmCalculators.irrigationTurnCost(
                  hours: _d(_dieselHours),
                  litresPerHour: _d(_dieselLph) <= 0 ? 3 : _d(_dieselLph),
                  dieselPrice: _d(_dieselPrice),
                ))}',
                strong: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            _card(t.t('calc_breakeven_title'), '⚖️', [
              _field(_beCost, t.t('calc_total_cost'), prefix: 'Rs '),
              _row([
                _field(_beArea, t.t('area')),
                _field(_bePrice, t.t('calc_price_per_maund'), prefix: 'Rs '),
              ]),
              _field(_beYield, t.t('calc_yield_maund')),
              _result(
                t,
                '${t.t('calc_breakeven_yield')}: ${_num(FarmCalculators.breakEvenMaundPerAcre(
                  totalCost: _d(_beCost),
                  areaAcres: _d(_beArea),
                  pricePerMaund: _d(_bePrice),
                ))} ${t.t('calc_maund_acre')}',
              ),
              _result(
                t,
                '${t.t('calc_expected_profit')}: ${CurrencyHelper.formatPkr(FarmCalculators.expectedProfit(
                  yieldMaundPerAcre: _d(_beYield),
                  breakEvenMaundPerAcre: FarmCalculators.breakEvenMaundPerAcre(
                    totalCost: _d(_beCost),
                    areaAcres: _d(_beArea),
                    pricePerMaund: _d(_bePrice),
                  ),
                  pricePerMaund: _d(_bePrice),
                  areaAcres: _d(_beArea),
                ))}',
                strong: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            _card(t.t('calc_batai_title'), '🌾', [
              _row([
                _field(_bataiYield, t.t('calc_total_yield')),
                _field(_bataiShare, t.t('lease_share'), suffix: '%'),
              ]),
              _field(_bataiPrice, t.t('calc_price_per_maund'), prefix: 'Rs '),
              _result(
                t,
                '${t.t('calc_your_share')}: ${_num(FarmCalculators.bataiShareMaund(
                  totalYieldMaund: _d(_bataiYield),
                  sharePercent: _d(_bataiShare),
                ))} ${t.t('calc_maund')}',
              ),
              _result(
                t,
                '${t.t('calc_share_value')}: ${CurrencyHelper.formatPkr(FarmCalculators.bataiShareValue(
                  totalYieldMaund: _d(_bataiYield),
                  sharePercent: _d(_bataiShare),
                  pricePerMaund: _d(_bataiPrice),
                ))}',
                strong: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            _card(t.t('calc_converter_title'), '📐', [
              Row(
                children: [
                  Expanded(
                    child: _field(_convValue, t.t('calc_value')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _dropdown(_convFrom, _areaUnits, (v) =>
                        setState(() => _convFrom = v ?? 'acre')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _dropdown(_convTo, _areaUnits, (v) =>
                        setState(() => _convTo = v ?? 'kanal')),
                  ),
                ],
              ),
              _result(
                t,
                '${_num(FarmCalculators.areaFromAcres(
                  FarmCalculators.areaToAcres(_d(_convValue), _convFrom),
                  _convTo,
                ))} $_convTo',
                strong: true,
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _field(_yieldValue, t.t('calc_yield')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _dropdown(_yieldUnit, _yieldUnits, (v) =>
                        setState(() => _yieldUnit = v ?? 'kg')),
                  ),
                ],
              ),
              _result(
                t,
                '${_num(FarmCalculators.yieldToMaund(_d(_yieldValue), _yieldUnit))} '
                '${t.t('calc_maund')}',
                strong: true,
              ),
            ]),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // Seed calculator uses its own area-unit dropdown.

  Widget _card(String title, String emoji, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _row(List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: children[i]),
            ],
          ],
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label, {
    String prefix = '',
    String suffix = '',
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(fontSize: 14, color: AppTheme.textPrimary(context)),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          prefixText: prefix.isEmpty ? null : prefix,
          suffixText: suffix.isEmpty ? null : suffix,
        ),
      ),
    );
  }

  Widget _dropdown(String value, List<String> options, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(isDense: true),
      items: options
          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _areaDropdown(String value) {
    return _dropdown(value, _areaUnits, (v) {
      setState(() => _convFromSeed = v ?? 'acre');
    });
  }

  Widget _result(AppStrings t, String text, {bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: strong ? 15 : 13,
          fontWeight: strong ? FontWeight.bold : FontWeight.w500,
          color: strong
              ? AppTheme.onSoftAccent(context)
              : AppTheme.textSecondary(context),
        ),
      ),
    );
  }
}
