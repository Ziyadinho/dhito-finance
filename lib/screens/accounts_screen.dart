import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../providers/finance_provider.dart';
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_toast.dart';

typedef _PeriodRange = ({DateTime start, DateTime end});
typedef _PeriodTotals = ({double income, double expenses});

enum _AccountsPeriod { day, week, month }

extension _AccountsPeriodX on _AccountsPeriod {
  String get label {
    switch (this) {
      case _AccountsPeriod.day:
        return 'Daily';
      case _AccountsPeriod.week:
        return 'Weekly';
      case _AccountsPeriod.month:
        return 'Monthly';
    }
  }

  String get summaryLabel {
    switch (this) {
      case _AccountsPeriod.day:
        return 'Today';
      case _AccountsPeriod.week:
        return 'This week';
      case _AccountsPeriod.month:
        return 'This month';
    }
  }

  String get shortLabel {
    switch (this) {
      case _AccountsPeriod.day:
        return 'Day';
      case _AccountsPeriod.week:
        return 'Week';
      case _AccountsPeriod.month:
        return 'Month';
    }
  }
}

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  _AccountsPeriod _period = _AccountsPeriod.month;

  _PeriodRange _rangeFor(_AccountsPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case _AccountsPeriod.day:
        final start = DateTime(now.year, now.month, now.day);
        return (
          start: start,
          end: DateTime(now.year, now.month, now.day, 23, 59, 59),
        );
      case _AccountsPeriod.week:
        final startOfDay = DateTime(now.year, now.month, now.day);
        final start = startOfDay.subtract(Duration(days: now.weekday - 1));
        return (
          start: start,
          end: start.add(const Duration(days: 7)).subtract(
                const Duration(seconds: 1),
              ),
        );
      case _AccountsPeriod.month:
        return (
          start: DateTime(now.year, now.month),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
    }
  }

  _PeriodTotals _totalsForAccount(
    FinanceProvider finance,
    String accountId,
    _PeriodRange range,
  ) {
    final transactions = finance.getTransactionsForPeriod(
      range.start,
      range.end,
      accountId: accountId,
    );
    final income = transactions
        .where((transaction) => transaction.type == TransactionType.income)
        .fold(0.0, (sum, transaction) => sum + transaction.amount);
    final expenses = transactions
        .where((transaction) => transaction.type == TransactionType.expense)
        .fold(0.0, (sum, transaction) => sum + transaction.amount);
    return (income: income, expenses: expenses);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currency = context.watch<UserProvider>().user?.currency ?? 'USD';
    final balances = finance.getAccountBalances();
    final total = finance.getTotalBalance();
    final range = _rangeFor(_period);
    final periodTotalsByAccount = {
      for (final balance in balances)
        balance.account.id:
            _totalsForAccount(finance, balance.account.id, range)
    };
    final totalIncome = periodTotalsByAccount.values
        .fold(0.0, (sum, totals) => sum + totals.income);
    final totalExpenses = periodTotalsByAccount.values
        .fold(0.0, (sum, totals) => sum + totals.expenses);

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            _AccountsHeader(
              onAdd: () => context.push('/add-account'),
            ),
            Expanded(
              child: balances.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                      child: Column(
                        children: [
                          _AccountsOverviewCard(
                            total: total,
                            income: totalIncome,
                            expenses: totalExpenses,
                            count: balances.length,
                            currency: currency,
                            period: _period,
                            onPeriodChanged: (period) {
                              setState(() => _period = period);
                            },
                          ),
                          const SizedBox(height: 16),
                          _EmptyAccountsCard(
                            onAdd: () => context.push('/add-account'),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                          child: _AccountsOverviewCard(
                            total: total,
                            income: totalIncome,
                            expenses: totalExpenses,
                            count: balances.length,
                            currency: currency,
                            period: _period,
                            onPeriodChanged: (period) {
                              setState(() => _period = period);
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                          child: _AccountsListHeader(count: balances.length),
                        ),
                        Expanded(
                          child: ReorderableListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                            buildDefaultDragHandles: false,
                            proxyDecorator: (child, index, animation) {
                              return Material(
                                color: Colors.transparent,
                                child: ScaleTransition(
                                  scale: Tween<double>(
                                    begin: 1,
                                    end: 1.02,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                            onReorder: finance.reorderAccounts,
                            itemCount: balances.length,
                            itemBuilder: (context, index) {
                              final balance = balances[index];
                              final periodTotals =
                                  periodTotalsByAccount[balance.account.id] ??
                                      (income: 0.0, expenses: 0.0);
                              return _AccountCard(
                                key: ValueKey(balance.account.id),
                                balance: balance,
                                period: _period,
                                periodIncome: periodTotals.income,
                                periodExpenses: periodTotals.expenses,
                                currency: currency,
                                reorderIndex: index,
                                onDelete: () => _confirmDelete(
                                  context,
                                  finance,
                                  balance.account.id,
                                  balance.account.name,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    FinanceProvider finance,
    String id,
    String name,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Delete Account',
          style: TextStyle(color: context.appForeground),
        ),
        content: Text(
          'Delete "$name" and all its transactions? This cannot be undone.',
          style: TextStyle(color: context.appMutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await finance.deleteAccount(id);
              if (!context.mounted) return;
              AppToast.show(
                context,
                'Account deleted successfully.',
                type: AppToastType.success,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            child: Text(
              'Delete',
              style: TextStyle(color: context.appExpense),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountsHeader extends StatelessWidget {
  final VoidCallback onAdd;

  const _AccountsHeader({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Accounts',
                  style: TextStyle(
                    color: context.appForeground,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Wallets, banks, and balances',
                  style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Add account',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: context.appPrimary.withValues(
                      alpha: context.isDarkMode ? 0.18 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.appPrimary.withValues(alpha: 0.26),
                    ),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: context.appPrimary,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountsOverviewCard extends StatelessWidget {
  final double total;
  final double income;
  final double expenses;
  final int count;
  final String currency;
  final _AccountsPeriod period;
  final ValueChanged<_AccountsPeriod> onPeriodChanged;

  const _AccountsOverviewCard({
    required this.total,
    required this.income,
    required this.expenses,
    required this.count,
    required this.currency,
    required this.period,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.primaryPanelGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Net Worth',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _PeriodSwitch(
                selected: period,
                onChanged: onPeriodChanged,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatCurrency(total, currency),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${period.summaryLabel} activity',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$count account${count == 1 ? '' : 's'}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _OverviewMetric(
                  label: '${period.shortLabel} Income',
                  value: formatCurrency(income, currency),
                  icon: Icons.arrow_downward_rounded,
                  color: context.appIncome,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OverviewMetric(
                  label: '${period.shortLabel} Expenses',
                  value: formatCurrency(expenses, currency),
                  icon: Icons.arrow_upward_rounded,
                  color: context.appExpense,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _OverviewMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSwitch extends StatelessWidget {
  final _AccountsPeriod selected;
  final ValueChanged<_AccountsPeriod> onChanged;

  const _PeriodSwitch({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final period in _AccountsPeriod.values)
            _PeriodSwitchButton(
              period: period,
              selected: selected == period,
              onTap: () => onChanged(period),
            ),
        ],
      ),
    );
  }
}

class _PeriodSwitchButton extends StatelessWidget {
  final _AccountsPeriod period;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodSwitchButton({
    required this.period,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          period.label,
          style: TextStyle(
            color: selected ? context.appPrimary : Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _AccountsListHeader extends StatelessWidget {
  final int count;

  const _AccountsListHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Your Accounts',
            style: TextStyle(
              color: context.appForeground,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '$count total',
          style: TextStyle(
            color: context.appMutedForeground,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EmptyAccountsCard extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyAccountsCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.appBorder),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: context.appPrimary.withValues(
                alpha: context.isDarkMode ? 0.16 : 0.12,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: context.appPrimary,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No accounts yet',
            style: TextStyle(
              color: context.appForeground,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add cash, bank, mobile money, or savings accounts to organize your balances.',
            style: TextStyle(
              color: context.appMutedForeground,
              fontSize: 13,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Account'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final AccountBalance balance;
  final _AccountsPeriod period;
  final double periodIncome;
  final double periodExpenses;
  final String currency;
  final int reorderIndex;
  final VoidCallback onDelete;

  const _AccountCard({
    super.key,
    required this.balance,
    required this.period,
    required this.periodIncome,
    required this.periodExpenses,
    required this.currency,
    required this.reorderIndex,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final account = balance.account;
    final balanceColor =
        balance.currentBalance >= 0 ? context.appIncome : context.appExpense;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.appBorder),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: account.color.withValues(
                    alpha: context.isDarkMode ? 0.16 : 0.14,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  account.type.icon,
                  color: account.color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appForeground,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      account.provider?.isNotEmpty == true
                          ? '${account.type.label} - ${account.provider}'
                          : account.type.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appMutedForeground,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 112,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: 112,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatCurrency(balance.currentBalance, currency),
                          maxLines: 1,
                          style: TextStyle(
                            color: balanceColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ReorderableDragStartListener(
                          index: reorderIndex,
                          child: _AccountActionButton(
                            icon: Icons.drag_indicator_rounded,
                            color: context.appMutedForeground,
                            tooltip: 'Reorder',
                          ),
                        ),
                        const SizedBox(width: 6),
                        _AccountActionButton(
                          icon: Icons.delete_outline_rounded,
                          color: context.appMutedForeground,
                          tooltip: 'Delete',
                          onTap: onDelete,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Initial',
                  value: formatCurrency(account.initialBalance, currency),
                  color: context.appPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(
                  label: '${period.shortLabel} In',
                  value: formatCurrency(periodIncome, currency),
                  color: context.appIncome,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(
                  label: '${period.shortLabel} Out',
                  value: formatCurrency(periodExpenses, currency),
                  color: context.appExpense,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onTap;

  const _AccountActionButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.appCardAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.appBorder),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDarkMode ? 0.10 : 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: context.isDarkMode ? 0.12 : 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.appMutedForeground,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
