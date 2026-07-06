import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../providers/user_provider.dart';
import '../models/category.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/category_icon_widget.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final user = context.watch<UserProvider>().user;
    final currency = user?.currency ?? 'USD';
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    final totals = finance.getPeriodTotals(start, end);
    final totalBalance = finance.getTotalBalance();
    final recent = finance.transactions.take(5).toList();

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_greeting()},',
                            style: TextStyle(
                                color: context.appMutedForeground,
                                fontSize: 14,
                                fontWeight: FontWeight.w500)),
                        Text(user?.name ?? 'there',
                            style: TextStyle(
                                color: context.appForeground,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  _HeaderProfileButton(
                    avatarLetter: user?.avatarLetter ?? '?',
                    onTap: () => context.go('/main/profile'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Balance card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: context.primaryPanelGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: context.appCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Balance',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(
                      formatCurrency(totalBalance, currency),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _BalanceStat(
                            label: 'Income',
                            amount: totals.income,
                            currency: currency,
                            color: context.appIncome,
                            icon: Icons.arrow_downward_rounded),
                        const SizedBox(width: 20),
                        _BalanceStat(
                            label: 'Expenses',
                            amount: totals.expenses,
                            currency: currency,
                            color: context.appExpense,
                            icon: Icons.arrow_upward_rounded),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Quick actions
              Row(
                children: [
                  _QuickAction(
                      icon: Icons.add_rounded,
                      label: 'Add',
                      color: context.appPrimary,
                      onTap: () => context.push('/add-transaction')),
                  const SizedBox(width: 12),
                  _QuickAction(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Accounts',
                      color: context.appIncome,
                      onTap: () => context.go('/main/accounts')),
                  const SizedBox(width: 12),
                  _QuickAction(
                      icon: Icons.bar_chart_rounded,
                      label: 'Reports',
                      color: context.appPurple,
                      onTap: () => context.go('/main/reports')),
                  const SizedBox(width: 12),
                  _QuickAction(
                      icon: Icons.track_changes_rounded,
                      label: 'Budget',
                      color: context.appWarning,
                      onTap: () => context.go('/main/budget')),
                ],
              ),
              const SizedBox(height: 28),

              // Recent transactions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent',
                      style: TextStyle(
                          color: context.appForeground,
                          fontSize: 18,
                          fontWeight: FontWeight.w600)),
                  TextButton(
                    onPressed: () => context.go('/main/transactions'),
                    child: Text('See all',
                        style:
                            TextStyle(color: context.appPrimary, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: context.appCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: context.appBorder),
                    boxShadow: context.appCardShadow,
                  ),
                  child: Center(
                      child: Text(
                          'No transactions yet.\nTap + to add your first one.',
                          style: TextStyle(
                              color: context.appMutedForeground,
                              fontWeight: FontWeight.w500),
                          textAlign: TextAlign.center)),
                )
              else
                ...recent.map((t) {
                  final cat = getCategoryById(t.categoryId);
                  final isExpense = t.type == TransactionType.expense;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.appCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.appBorder),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Row(
                      children: [
                        if (cat != null)
                          CategoryIconWidget(
                              category: cat, size: 40, iconSize: 18)
                        else
                          Icon(Icons.circle, color: context.appMutedForeground),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cat?.name ?? 'Unknown',
                                  style: TextStyle(
                                      color: context.appForeground,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 14)),
                              if (t.description.isNotEmpty)
                                Text(t.description,
                                    style: TextStyle(
                                        color: context.appMutedForeground,
                                        fontSize: 12)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${isExpense ? '-' : '+'}${formatCurrency(t.amount, currency)}',
                              style: TextStyle(
                                  color: isExpense
                                      ? context.appExpense
                                      : context.appIncome,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14),
                            ),
                            Text(formatShortDate(t.date),
                                style: TextStyle(
                                    color: context.appMutedForeground,
                                    fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderProfileButton extends StatelessWidget {
  final String avatarLetter;
  final VoidCallback onTap;

  const _HeaderProfileButton({
    required this.avatarLetter,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Profile',
      child: Semantics(
        button: true,
        label: 'Profile',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.appPrimary.withValues(
                      alpha: context.isDarkMode ? 0.20 : 0.14,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.appPrimary.withValues(
                        alpha: context.isDarkMode ? 0.48 : 0.22,
                      ),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    avatarLetter,
                    style: TextStyle(
                      color: context.appPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Profile',
                  style: TextStyle(
                    color: context.appPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: context.appPrimary,
                    decorationThickness: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final Color color;
  final IconData icon;
  const _BalanceStat(
      {required this.label,
      required this.amount,
      required this.currency,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.74),
                          fontSize: 10,
                          fontWeight: FontWeight.w600)),
                  Text(formatCurrency(amount, currency),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: context.appCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color.withValues(alpha: context.isDarkMode ? 0.18 : 0.34),
            ),
            boxShadow: context.isDarkMode
                ? const []
                : [
                    BoxShadow(
                      color: color.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color:
                      color.withValues(alpha: context.isDarkMode ? 0.15 : 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      color: context.appForeground,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
