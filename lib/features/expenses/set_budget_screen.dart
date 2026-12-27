import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/utils/budget_store.dart';
import '../../core/utils/user_store.dart';
import '../../core/utils/units.dart';

class SetBudgetScreen extends StatefulWidget {
  const SetBudgetScreen({super.key});

  @override
  State<SetBudgetScreen> createState() => _SetBudgetScreenState();
}

class _SetBudgetScreenState extends State<SetBudgetScreen> {
  final _totalController = TextEditingController();
  final _perUnitController = TextEditingController();

  String _mode = 'total'; // 'total' | 'per_unit'
  String _unit = 'Acre';
  double _userLand = 0;
  bool _loading = true;

  final List<String> _units = ['Acre', 'Kanal'];

  double get _estimatedTotal {
    final perUnit = double.tryParse(_perUnitController.text.trim()) ?? 0;
    return perUnit * Units.fromAcres(_userLand, _unit);
  }

  String _fmtNum(num n) {
    final s = n.toStringAsFixed(0);
    if (s.length <= 3) return s;
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final b = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) b.write(',');
      b.write(rest[i]);
    }
    return '$b,$last3';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await UserStore.getCurrentUser();
    final budget = await BudgetStore.loadBudget();
    final mode = await BudgetStore.loadMode();
    final unit = await BudgetStore.loadUnit();
    final perUnit = await BudgetStore.loadPerUnit();

    if (!mounted) return;
    setState(() {
      _userLand = ((user?['landAcres'] ?? 0) as num).toDouble();
      _totalController.text =
      budget > 0 ? budget.toStringAsFixed(0) : '';
      _perUnitController.text =
      perUnit > 0 ? perUnit.toStringAsFixed(0) : '';
      _mode = mode;
      _unit = unit;
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (_mode == 'total') {
      final amount = double.tryParse(_totalController.text.trim()) ?? 0;
      if (amount <= 0) {
        _showError('Please enter a valid total budget');
        return;
      }
      await BudgetStore.saveMode('total');
      await BudgetStore.saveBudget(amount);
    } else {
      final perUnit =
          double.tryParse(_perUnitController.text.trim()) ?? 0;
      if (perUnit <= 0) {
        _showError('Please enter a valid budget per unit');
        return;
      }
      await BudgetStore.saveMode('per_unit');
      await BudgetStore.saveUnit(_unit);
      await BudgetStore.savePerUnit(perUnit);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Budget saved'),
        backgroundColor: AppTheme.primary,
      ),
    );
    context.pop();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.red),
    );
  }

  @override
  void dispose() {
    _totalController.dispose();
    _perUnitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Set season budget'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'How do you want to set your budget?',
                style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
              ),
              const SizedBox(height: AppSpacing.lg),

              Row(
                children: [
                  Expanded(
                    child: _modeCard(
                      title: 'Total budget',
                      subtitle: 'One amount for the whole farm',
                      icon: '💰',
                      selected: _mode == 'total',
                      onTap: () => setState(() => _mode = 'total'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _modeCard(
                      title: 'Per unit',
                      subtitle: 'Rs per acre / kanal',
                      icon: '📏',
                      selected: _mode == 'per_unit',
                      onTap: () => setState(() => _mode = 'per_unit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_mode == 'total') ...[
                Text(
                  'Total budget (Rs)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _totalController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: '500000',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                ),
              ] else ...[
                Text(
                  'Budget per unit',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _perUnitController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: '20000',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _unit,
                        decoration:
                        const InputDecoration(labelText: 'Unit'),
                        items: _units
                            .map((u) => DropdownMenuItem(
                          value: u,
                          child: Text(u),
                        ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _unit = v ?? 'Acre'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, AppTheme.lightGreen),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          color: AppTheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your land is ${_userLand.toStringAsFixed(1)} acres '
                          '(${Units.fromAcres(_userLand, _unit).toStringAsFixed(1)} $_unit). '
                          'Estimated total: Rs ${_fmtNum(_estimatedTotal)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _save,
                child: const Text('Save budget'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeCard({
    required String title,
    required String subtitle,
    required String icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.softAccent(context, AppTheme.lightGreen)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected
                ? AppTheme.primary
                : AppTheme.cardBorder(context),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected ? AppTheme.primary : AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
