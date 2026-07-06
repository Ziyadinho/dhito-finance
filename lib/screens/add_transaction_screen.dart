import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/category_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/user_provider.dart';
import '../models/category.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_toast.dart';
import '../widgets/category_icon_widget.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  TransactionType _type = TransactionType.expense;
  final _amountController = TextEditingController();
  final _descController = TextEditingController();
  Category? _selectedCategory;
  String? _selectedAccountId;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final accounts = context.read<FinanceProvider>().accounts;
    if (accounts.isNotEmpty) _selectedAccountId = accounts.first.id;
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null ||
        amount <= 0 ||
        _selectedCategory == null ||
        _selectedAccountId == null) {
      AppToast.show(
        context,
        'Enter an amount and choose a category and account.',
        type: AppToastType.error,
      );
      return;
    }

    setState(() => _saving = true);
    final finance = context.read<FinanceProvider>();
    final budget = context.read<BudgetProvider>();
    final currency = context.read<UserProvider>().user?.currency ?? 'USD';

    // Check budget before adding
    String? alert;
    if (_type == TransactionType.expense) {
      alert = budget.checkBudgetAlert(
          _selectedCategory!.id, amount, finance.transactions);
    }

    await finance.addTransaction(
      type: _type,
      amount: amount,
      categoryId: _selectedCategory!.id,
      accountId: _selectedAccountId!,
      description: _descController.text.trim(),
      date: _date,
    );

    if (mounted) {
      if (alert == 'over') {
        final spent = budget.getSpentForCategory(
            _selectedCategory!.id, finance.transactions);
        final b = budget.budgets
            .firstWhere((b) => b.categoryId == _selectedCategory!.id);
        _showBudgetAlert(context, '🚨 Over Budget!',
            'You\'ve exceeded your ${_selectedCategory!.name} budget!\n\nSpent: ${formatCurrency(spent, currency)}\nLimit: ${formatCurrency(b.limit, currency)}');
      } else if (alert == 'warning') {
        _showBudgetAlert(context, '⚠️ Approaching Limit',
            'You\'ve used 80%+ of your ${_selectedCategory!.name} budget this month.');
      } else {
        AppToast.show(
          context,
          '${_type == TransactionType.expense ? 'Expense' : 'Income'} saved successfully.',
          type: AppToastType.success,
        );
      }
      context.pop();
    }
  }

  void _showBudgetAlert(BuildContext context, String title, String body) {
    final toastType = title.toLowerCase().contains('over')
        ? AppToastType.error
        : AppToastType.warning;
    AppToast.show(
      context,
      '$title ${body.replaceAll('\n', ' ')}',
      type: toastType,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final isExpense = _type == TransactionType.expense;
    final accentColor = isExpense ? context.appExpense : context.appIncome;
    final canSave = _selectedCategory != null &&
        _amountController.text.trim().isNotEmpty &&
        _selectedAccountId != null;
    final categories = _type == TransactionType.income
        ? categoryProvider.incomeCategories
        : categoryProvider.expenseCategories;

    if (_selectedCategory != null &&
        !categories.any((category) => category.id == _selectedCategory!.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _selectedCategory = null);
        }
      });
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
          title: const Text('Add Transaction'),
          backgroundColor: context.appBackground,
          elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: context.appCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.appBorder)),
              child: Row(children: [
                _TypeBtn(
                    label: 'Expense',
                    icon: Icons.arrow_upward_rounded,
                    selected: isExpense,
                    color: context.appExpense,
                    onTap: () => setState(() {
                          _type = TransactionType.expense;
                          _selectedCategory = null;
                        })),
                _TypeBtn(
                    label: 'Income',
                    icon: Icons.arrow_downward_rounded,
                    selected: !isExpense,
                    color: context.appIncome,
                    onTap: () => setState(() {
                          _type = TransactionType.income;
                          _selectedCategory = null;
                        })),
              ]),
            ),
            const SizedBox(height: 24),

            // Amount
            Center(
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                  Text('\$',
                      style: TextStyle(
                          color: accentColor,
                          fontSize: 36,
                          fontWeight: FontWeight.w700)),
                  IntrinsicWidth(
                      child: TextField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                        color: accentColor,
                        fontSize: 52,
                        fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                        hintText: '0.00',
                        hintStyle: TextStyle(
                            color: accentColor.withValues(alpha: 0.4)),
                        border: InputBorder.none,
                        filled: false,
                        isDense: true),
                  )),
                ])),
            const SizedBox(height: 24),

            // Account
            Text('Account',
                style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8)),
            const SizedBox(height: 8),
            SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: finance.accounts.map((acc) {
                    final sel = _selectedAccountId == acc.id;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedAccountId = acc.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: sel
                              ? acc.color.withValues(
                                  alpha: context.isDarkMode ? 0.18 : 0.16)
                              : context.appCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: sel ? acc.color : context.appBorder,
                          ),
                        ),
                        child: Row(children: [
                          Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: acc.color, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Text(acc.name,
                              style: TextStyle(
                                  color: sel
                                      ? acc.color
                                      : context.appMutedForeground,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500)),
                        ]),
                      ),
                    );
                  }).toList(),
                )),
            const SizedBox(height: 20),

            // Description
            TextField(
              controller: _descController,
              style: TextStyle(color: context.appForeground),
              decoration: InputDecoration(
                  hintText: 'Description (optional)',
                  prefixIcon: Icon(Icons.edit_outlined,
                      color: context.appMutedForeground)),
            ),
            const SizedBox(height: 12),

            // Date
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now());
                if (picked != null) setState(() => _date = picked);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                decoration: BoxDecoration(
                    color: context.appCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.appBorder)),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined,
                      color: context.appMutedForeground, size: 18),
                  const SizedBox(width: 12),
                  Text(formatDate(_date),
                      style: TextStyle(
                          color: context.appForeground, fontSize: 15)),
                ]),
              ),
            ),
            const SizedBox(height: 24),

            // Category
            Text('Category',
                style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.85),
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                final sel = _selectedCategory?.id == cat.id;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: sel
                          ? cat.color.withValues(
                              alpha: context.isDarkMode ? 0.17 : 0.22)
                          : context.appCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel ? cat.color : context.appBorder,
                        width: sel ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CategoryIconWidget(
                              category: cat, size: 38, iconSize: 17),
                          const SizedBox(height: 6),
                          Text(cat.name,
                              style: TextStyle(
                                  color: sel
                                      ? context.appForeground
                                      : context.appForeground,
                                  fontSize: 10,
                                  fontWeight:
                                      sel ? FontWeight.w700 : FontWeight.w600),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        ]),
                  ),
                );
              },
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
        child: ElevatedButton(
          onPressed: _saving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: canSave ? accentColor : context.appMuted,
            foregroundColor:
                canSave ? Colors.white : context.appMutedForeground,
            disabledBackgroundColor:
                accentColor.withValues(alpha: context.isDarkMode ? 0.14 : 0.12),
            disabledForegroundColor: accentColor.withValues(alpha: 0.62),
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Text(
              _saving ? 'Saving...' : 'Add ${isExpense ? 'Expense' : 'Income'}',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _TypeBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TypeBtn(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: selected ? color : Colors.transparent,
                borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon,
                  size: 16,
                  color: selected ? Colors.white : context.appMutedForeground),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color:
                          selected ? Colors.white : context.appMutedForeground,
                      fontWeight: FontWeight.w600,
                      fontSize: 15)),
            ]),
          ),
        ),
      );
}
