import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../providers/user_provider.dart';
import '../models/category.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

enum ReportPeriod { thisWeek, thisMonth, last3Months, thisYear }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.thisMonth;

  ({DateTime start, DateTime end}) _range() {
    final now = DateTime.now();
    switch (_period) {
      case ReportPeriod.thisWeek:
        final weekday = now.weekday;
        final start = now.subtract(Duration(days: weekday - 1));
        return (
          start: DateTime(start.year, start.month, start.day),
          end: DateTime(now.year, now.month, now.day, 23, 59, 59)
        );
      case ReportPeriod.thisMonth:
        return (
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59)
        );
      case ReportPeriod.last3Months:
        final start = DateTime(now.year, now.month - 2, 1);
        return (
          start: start,
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59)
        );
      case ReportPeriod.thisYear:
        return (
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year, 12, 31, 23, 59, 59)
        );
    }
  }

  String get _periodLabel {
    switch (_period) {
      case ReportPeriod.thisWeek:
        return 'This Week';
      case ReportPeriod.thisMonth:
        return 'This Month';
      case ReportPeriod.last3Months:
        return 'Last 3 Months';
      case ReportPeriod.thisYear:
        return 'This Year';
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currency = context.watch<UserProvider>().user?.currency ?? 'USD';
    final range = _range();
    final totals = finance.getPeriodTotals(range.start, range.end);
    final spending =
        finance.getCategorySpending(start: range.start, end: range.end);
    final sorted = spending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reports',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: context.appForeground)),
              const SizedBox(height: 16),

              // Period selector
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ReportPeriod.values.map((p) {
                    final selected = p == _period;
                    return GestureDetector(
                      onTap: () => setState(() => _period = p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(
                          color:
                              selected ? context.appPrimary : context.appCard,
                          border: Border.all(
                            color: selected
                                ? context.appPrimary
                                : context.appBorder,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          p == ReportPeriod.thisWeek
                              ? 'Week'
                              : p == ReportPeriod.thisMonth
                                  ? 'Month'
                                  : p == ReportPeriod.last3Months
                                      ? '3 Months'
                                      : 'Year',
                          style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : context.appMutedForeground,
                              fontSize: 13,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),

              // Summary cards
              Row(children: [
                Expanded(
                    child: _SummaryCard(
                        label: 'Income',
                        amount: totals.income,
                        currency: currency,
                        color: context.appIncome)),
                const SizedBox(width: 12),
                Expanded(
                    child: _SummaryCard(
                        label: 'Expenses',
                        amount: totals.expenses,
                        currency: currency,
                        color: context.appExpense)),
              ]),
              const SizedBox(height: 12),
              _SummaryCard(
                label: 'Net Balance',
                amount: totals.income - totals.expenses,
                currency: currency,
                color: (totals.income - totals.expenses) >= 0
                    ? context.appIncome
                    : context.appExpense,
                wide: true,
              ),
              const SizedBox(height: 28),

              if (sorted.isNotEmpty) ...[
                // Pie chart
                Text('By Category',
                    style: TextStyle(
                        color: context.appForeground,
                        fontSize: 18,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: PieChart(PieChartData(
                    sections: sorted.take(6).map((e) {
                      final cat = getCategoryById(e.key);
                      return PieChartSectionData(
                        value: e.value,
                        color: cat?.color ?? context.appMutedForeground,
                        radius: 60,
                        title: '',
                      );
                    }).toList(),
                    sectionsSpace: 2,
                    centerSpaceRadius: 50,
                  )),
                ),
                const SizedBox(height: 20),

                // Category breakdown
                ...sorted.map((e) {
                  final cat = getCategoryById(e.key);
                  final pct = totals.expenses > 0
                      ? (e.value / totals.expenses * 100).round()
                      : 0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.appCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.appBorder),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Row(children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                            color: cat?.color ?? context.appMutedForeground,
                            shape: BoxShape.circle),
                      ),
                      Expanded(
                          child: Text(cat?.name ?? e.key,
                              style: TextStyle(
                                  color: context.appForeground, fontSize: 14))),
                      Text('$pct%',
                          style: TextStyle(
                              color: context.appMutedForeground, fontSize: 12)),
                      const SizedBox(width: 12),
                      Text(formatCurrency(e.value, currency),
                          style: TextStyle(
                              color: context.appExpense,
                              fontWeight: FontWeight.w600)),
                    ]),
                  );
                }),
              ] else
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: context.appCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: context.appBorder),
                    boxShadow: context.appCardShadow,
                  ),
                  child: Center(
                      child: Text('No expenses in $_periodLabel',
                          style: TextStyle(color: context.appMutedForeground))),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final Color color;
  final bool wide;
  const _SummaryCard(
      {required this.label,
      required this.amount,
      required this.currency,
      required this.color,
      this.wide = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: context.appCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.appBorder),
          boxShadow: context.appCardShadow,
        ),
        child: wide
            ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(label,
                    style: TextStyle(
                        color: context.appMutedForeground, fontSize: 14)),
                Text(formatCurrency(amount, currency),
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 20)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label,
                    style: TextStyle(
                        color: context.appMutedForeground, fontSize: 12)),
                const SizedBox(height: 6),
                Text(formatCurrency(amount, currency),
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 18),
                    overflow: TextOverflow.ellipsis),
              ]),
      );
}
