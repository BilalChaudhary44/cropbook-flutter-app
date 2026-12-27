import 'package:flutter/material.dart';
import '../../app/app_theme.dart';
import '../utils/analytics_store.dart';

/// A compact, dependency-free income-vs-expense bar chart.
///
/// Used on the dashboard and the reports screen. It draws directly with a
/// [CustomPainter] so it works fully offline with no extra packages.
class IncomeExpenseChart extends StatelessWidget {
  final List<MonthTotals> months;
  final double height;
  final String emptyText;

  const IncomeExpenseChart({
    super.key,
    required this.months,
    this.height = 140,
    this.emptyText =
        'No records yet. Add expenses and sales to see this chart.',
  });

  @override
  Widget build(BuildContext context) {
    final isEmpty = months.every((m) => m.income == 0 && m.expense == 0);
    if (isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          emptyText,
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary(context),
          ),
        ),
      );
    }
    const labelSpace = 26.0;
    return Column(
      children: [
        SizedBox(
          height: height + labelSpace,
          child: CustomPaint(
            painter: _BarChartPainter(
              months: months,
              labelColor: AppTheme.textSecondary(context),
              axisColor: AppTheme.cardBorder(context),
              labelSpace: labelSpace,
            ),
            size: Size.infinite,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendDot(color: AppTheme.primary, label: 'Income'),
            SizedBox(width: 20),
            _LegendDot(color: AppTheme.red, label: 'Expense'),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }
}

/// Draws income/expense bars from real [months] data.
class _BarChartPainter extends CustomPainter {
  final List<MonthTotals> months;
  final Color labelColor;
  final Color axisColor;
  final double labelSpace;
  _BarChartPainter({
    required this.months,
    required this.labelColor,
    required this.axisColor,
    this.labelSpace = 26,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (months.isEmpty) return;

    final chartHeight = size.height - labelSpace;
    double maxV = 0;
    for (final m in months) {
      if (m.income > maxV) maxV = m.income;
      if (m.expense > maxV) maxV = m.expense;
    }
    if (maxV <= 0) maxV = 1;

    final barWidth = (size.width - 40) / months.length / 2.5;
    final gap = (size.width - 40) / months.length;

    final paintIncome = Paint()..color = AppTheme.primary;
    final paintExpense = Paint()..color = AppTheme.red;

    canvas.drawLine(
      Offset(12, chartHeight),
      Offset(size.width - 12, chartHeight),
      Paint()..color = axisColor..strokeWidth = 1,
    );

    for (int i = 0; i < months.length; i++) {
      final x = 20 + i * gap;
      final incomeH = (months[i].income / maxV) * chartHeight;
      final expenseH = (months[i].expense / maxV) * chartHeight;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, chartHeight - incomeH, barWidth, incomeH),
          const Radius.circular(4),
        ),
        paintIncome,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
              x + barWidth + 4, chartHeight - expenseH, barWidth, expenseH),
          const Radius.circular(4),
        ),
        paintExpense,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: months[i].label,
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2 + barWidth, chartHeight + 7));
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) => old.months != months;
}
