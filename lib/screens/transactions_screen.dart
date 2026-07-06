import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../providers/finance_provider.dart';
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/category_icon_widget.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  TransactionType? _filter;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currency = context.watch<UserProvider>().user?.currency ?? 'USD';
    var txns = finance.transactions;
    if (_filter != null) {
      txns = txns.where((t) => t.type == _filter).toList();
    }

    final accountMap = {
      for (final account in finance.accounts) account.id: account,
    };

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Transactions',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: context.appForeground,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.add_rounded,
                      color: context.appPrimary,
                      size: 28,
                    ),
                    onPressed: () => context.push('/add-transaction'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Income',
                    selected: _filter == TransactionType.income,
                    color: context.appIncome,
                    onTap: () => setState(
                      () => _filter = TransactionType.income,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Expenses',
                    selected: _filter == TransactionType.expense,
                    color: context.appExpense,
                    onTap: () => setState(
                      () => _filter = TransactionType.expense,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: txns.isEmpty
                  ? Center(
                      child: Text(
                        'No transactions found.',
                        style: TextStyle(color: context.appMutedForeground),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: txns.length,
                      itemBuilder: (ctx, i) {
                        final t = txns[i];
                        final cat = getCategoryById(t.categoryId);
                        final account = accountMap[t.accountId];
                        final isExpense = t.type == TransactionType.expense;

                        return Dismissible(
                          key: Key(t.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: context.appExpense,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) => finance.deleteTransaction(t.id),
                          child: _TransactionCard(
                            transaction: t,
                            category: cat,
                            account: account,
                            currency: currency,
                            isExpense: isExpense,
                            onTap: () => _showTransactionDetails(
                              context,
                              transaction: t,
                              category: cat,
                              account: account,
                              currency: currency,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetails(
    BuildContext context, {
    required Transaction transaction,
    required Category? category,
    required Account? account,
    required String currency,
  }) {
    final isExpense = transaction.type == TransactionType.expense;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          decoration: BoxDecoration(
            color: context.appCard,
            borderRadius: BorderRadius.circular(28),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.appBorder,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (category != null)
                        CategoryIconWidget(
                          category: category,
                          size: 52,
                          iconSize: 22,
                        )
                      else
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: context.appCardAlt,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.receipt_long_outlined,
                            color: context.appMutedForeground,
                          ),
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category?.name ?? 'Unknown category',
                              style: TextStyle(
                                color: context.appForeground,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isExpense
                                  ? 'Expense transaction'
                                  : 'Income transaction',
                              style: TextStyle(
                                color: isExpense
                                    ? context.appExpense
                                    : context.appIncome,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: context.appCardAlt,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Amount',
                          style: TextStyle(
                            color: context.appMutedForeground,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${isExpense ? '-' : '+'}${formatCurrency(transaction.amount, currency)}',
                          style: TextStyle(
                            color: isExpense
                                ? context.appExpense
                                : context.appIncome,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _DetailRow(
                    label: 'Account',
                    value: account?.name ?? 'Deleted account',
                  ),
                  _DetailRow(
                    label: 'Type',
                    value: isExpense ? 'Expense' : 'Income',
                  ),
                  _DetailRow(
                    label: 'Category',
                    value: category?.name ?? 'Unknown',
                  ),
                  _DetailRow(
                    label: 'Date',
                    value: formatDate(transaction.date),
                  ),
                  _DetailRow(
                    label: 'Note',
                    value: transaction.description.trim().isEmpty
                        ? 'No note added'
                        : transaction.description.trim(),
                    isMultiline: true,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: context.appBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final Account? account;
  final String currency;
  final bool isExpense;
  final VoidCallback onTap;

  const _TransactionCard({
    required this.transaction,
    required this.category,
    required this.account,
    required this.currency,
    required this.isExpense,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
        boxShadow: context.appCardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (category != null)
                  CategoryIconWidget(
                    category: category!,
                    size: 42,
                    iconSize: 19,
                  )
                else
                  Icon(
                    Icons.circle_outlined,
                    color: context.appMutedForeground,
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.name ?? 'Unknown',
                        style: TextStyle(
                          color: context.appForeground,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        account?.name ?? 'Deleted account',
                        style: TextStyle(
                          color: context.appMutedForeground,
                          fontSize: 12,
                        ),
                      ),
                      if (transaction.description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            transaction.description,
                            style: TextStyle(
                              color: context.appMutedForeground,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        formatDate(transaction.date),
                        style: TextStyle(
                          color: context.appMutedForeground,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isExpense ? '-' : '+'}${formatCurrency(transaction.amount, currency)}',
                      style: TextStyle(
                        color:
                            isExpense ? context.appExpense : context.appIncome,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.appMutedForeground,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isMultiline;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isMultiline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.appMutedForeground,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: context.appForeground,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
            maxLines: isMultiline ? null : 1,
            overflow: isMultiline ? null : TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? context.appPrimary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? chipColor.withValues(alpha: context.isDarkMode ? 0.2 : 0.16)
              : context.appCard,
          borderRadius: BorderRadius.circular(20),
          border: selected
              ? Border.all(color: chipColor.withValues(alpha: 0.62))
              : Border.all(color: context.appBorder),
          boxShadow: context.isDarkMode ? const [] : context.appCardShadow,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? chipColor : context.appMutedForeground,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
