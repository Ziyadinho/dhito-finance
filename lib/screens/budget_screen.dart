import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../providers/budget_provider.dart';
import '../providers/category_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_toast.dart';
import '../widgets/category_icon_widget.dart';

Color _statusColor(BuildContext context, String status) {
  if (status == 'over') return context.appExpense;
  if (status == 'warning') return context.appWarning;
  return context.appIncome;
}

String _statusLabel(String status) {
  if (status == 'over') return 'Over Budget';
  if (status == 'warning') return 'Near Limit';
  return 'On Track';
}

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  int _activeTab = 0;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final budget = context.watch<BudgetProvider>();
    final categories = context.watch<CategoryProvider>();
    final currency = context.watch<UserProvider>().user?.currency ?? 'USD';
    final statuses = budget.getCurrentMonthStatus(finance.transactions)
      ..sort((a, b) => b.percentage.compareTo(a.percentage));
    final budgetedIds = budget.budgets.map((item) => item.categoryId).toSet();
    final expenseCategories = categories.expenseCategories;
    final unbudgeted = expenseCategories
        .where((category) => !budgetedIds.contains(category.id))
        .toList();
    final totalLimit =
        budget.budgets.fold(0.0, (sum, item) => sum + item.limit);
    final totalSpent = statuses.fold(0.0, (sum, item) => sum + item.spent);
    final totalPct =
        totalLimit > 0 ? ((totalSpent / totalLimit) * 100).round() : 0;
    final overallStatus = totalPct >= 100
        ? 'over'
        : totalPct >= 80
            ? 'warning'
            : 'ok';
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Budgets',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: context.appForeground,
                          ),
                        ),
                        Text(
                          formatMonthYear(now),
                          style: TextStyle(
                            color: context.appMutedForeground,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showCategoryEditor(context),
                    icon: Icon(Icons.add_rounded, color: context.appPrimary),
                    tooltip: 'Create category',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _BudgetTabs(
                activeTab: _activeTab,
                onChanged: (index) => setState(() => _activeTab = index),
              ),
              const SizedBox(height: 20),
              if (_activeTab == 0) ...[
                if (budget.budgets.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: context.appCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.appBorder),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Spent',
                                  style: TextStyle(
                                    color: context.appMutedForeground,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  formatCurrency(totalSpent, currency),
                                  style: TextStyle(
                                    color: _statusColor(context, overallStatus),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Budget',
                                  style: TextStyle(
                                    color: context.appMutedForeground,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  formatCurrency(totalLimit, currency),
                                  style: TextStyle(
                                    color: context.appForeground,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _ProgressBar(
                          percentage: totalPct.toDouble(),
                          status: overallStatus,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _StatusBadge(
                              status: overallStatus,
                              extra: '$totalPct% used',
                            ),
                            Text(
                              '${formatCurrency((totalLimit - totalSpent).clamp(0, double.infinity), currency)} left',
                              style: TextStyle(
                                color: context.appMutedForeground,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _SectionLabel('YOUR BUDGETS'),
                  ...statuses.map(
                    (status) => _BudgetCard(
                      status: status,
                      currency: currency,
                      onTap: () => _showBudgetModal(
                        context,
                        budget,
                        status.budget.categoryId,
                        status.budget.limit,
                      ),
                      onLongPress: () => _confirmRemove(
                        context,
                        budget,
                        status.budget.categoryId,
                        status.categoryName,
                      ),
                    ),
                  ),
                  if (unbudgeted.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const _SectionLabel('ADD MORE BUDGETS'),
                    _AddBudgetList(
                      categories: unbudgeted,
                      onSelect: (category) => _showBudgetModal(
                        context,
                        budget,
                        category.id,
                        0,
                      ),
                    ),
                  ],
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: context.appCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.appBorder),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.track_changes_rounded,
                          size: 48,
                          color: context.appPrimary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No budgets yet',
                          style: TextStyle(
                            color: context.appForeground,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Set monthly limits below to track spending and get alerts before you overspend.',
                          style: TextStyle(color: context.appMutedForeground),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (unbudgeted.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const _SectionLabel('SET BUDGETS FOR CATEGORIES'),
                    _AddBudgetList(
                      categories: unbudgeted,
                      onSelect: (category) => _showBudgetModal(
                        context,
                        budget,
                        category.id,
                        0,
                      ),
                    ),
                  ],
                ],
              ] else ...[
                _CategoryManagerCard(
                  categories: expenseCategories,
                  onCreate: () => _showCategoryEditor(context),
                  onEdit: (category) =>
                      _showCategoryEditor(context, existing: category),
                  onDelete: (category) =>
                      _confirmDeleteCategory(context, category),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showBudgetModal(
    BuildContext context,
    BudgetProvider budget,
    String categoryId,
    double existing,
  ) {
    final controller = TextEditingController(
      text: existing > 0 ? existing.toStringAsFixed(0) : '',
    );
    final category = getCategoryById(categoryId);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 40,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category != null)
              Row(
                children: [
                  CategoryIconWidget(
                      category: category, size: 48, iconSize: 22),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: TextStyle(
                          color: context.appForeground,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Monthly budget limit',
                        style: TextStyle(
                          color: context.appMutedForeground,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(
                color: context.appForeground,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                prefixText: '\$ ',
                prefixStyle: TextStyle(
                  color: context.appPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
                hintText: '0',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You will get an alert at 80% and when you exceed this limit.',
              style: TextStyle(
                color: context.appMutedForeground,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.appMutedForeground,
                      side: BorderSide(color: context.appBorder),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () async {
                      final value = double.tryParse(
                        controller.text.replaceAll(',', ''),
                      );
                      if (value != null && value > 0) {
                        await budget.setBudget(categoryId, value);
                        if (!context.mounted) return;
                        AppToast.show(
                          context,
                          existing > 0
                              ? 'Budget updated successfully.'
                              : 'Budget created successfully.',
                          type: AppToastType.success,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.appPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      existing > 0 ? 'Update Budget' : 'Set Budget',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRemove(
    BuildContext context,
    BudgetProvider budget,
    String categoryId,
    String name,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.appCard,
        title: Text(
          'Remove Budget',
          style: TextStyle(color: context.appForeground),
        ),
        content: Text(
          'Remove the budget limit for $name?',
          style: TextStyle(color: context.appMutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await budget.removeBudget(categoryId);
              if (!context.mounted) return;
              AppToast.show(
                context,
                'Budget removed successfully.',
                type: AppToastType.success,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            child: Text(
              'Remove',
              style: TextStyle(color: context.appExpense),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCategory(BuildContext context, Category category) {
    final finance = context.read<FinanceProvider>();
    final budget = context.read<BudgetProvider>();
    final categories = context.read<CategoryProvider>();

    if (finance.hasTransactionsForCategory(category.id)) {
      AppToast.show(
        context,
        '${category.name} already has transactions. Delete or move those transactions first, then remove the category.',
        type: AppToastType.error,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.appCard,
        title: Text(
          'Delete Category',
          style: TextStyle(color: context.appForeground),
        ),
        content: Text(
          'Delete ${category.name}? Its budget will also be removed.',
          style: TextStyle(color: context.appMutedForeground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await budget.removeBudget(category.id);
              await categories.deleteCategory(category.id);
              await budget.removeBudgetsForMissingCategories(
                categories.categories.map((item) => item.id).toList(),
              );
              if (!context.mounted) return;
              AppToast.show(
                context,
                'Category deleted successfully.',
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

  void _showCategoryEditor(BuildContext context, {Category? existing}) {
    final provider = context.read<CategoryProvider>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    var selectedIcon = existing?.icon ?? categoryIconOptions.first;
    var selectedColor = existing?.color ?? categoryColorOptions.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'Create Category' : 'Edit Category',
                style: TextStyle(
                  color: context.appForeground,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'These categories appear in budgets and expense transactions.',
                style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: context.appForeground),
                decoration: InputDecoration(
                  hintText: 'Category name',
                  prefixIcon: Icon(
                    Icons.label_outline,
                    color: context.appMutedForeground,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'ICON',
                style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: categoryIconOptions.map((icon) {
                  final isSelected = icon.codePoint == selectedIcon.codePoint;
                  return GestureDetector(
                    onTap: () => setModalState(() => selectedIcon = icon),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? selectedColor.withValues(alpha: 0.18)
                            : context.appCardAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: isSelected
                            ? Border.all(color: selectedColor)
                            : null,
                      ),
                      child: Icon(
                        icon,
                        color: isSelected
                            ? selectedColor
                            : context.appMutedForeground,
                        size: 20,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text(
                'COLOR',
                style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: categoryColorOptions.map((color) {
                  final isSelected = color == selectedColor;
                  return GestureDetector(
                    onTap: () => setModalState(() => selectedColor = color),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 3)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.appMutedForeground,
                        side: BorderSide(color: context.appBorder),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return;
                        if (existing == null) {
                          await provider.addCategory(
                            name: name,
                            icon: selectedIcon,
                            color: selectedColor,
                            type: TransactionType.expense,
                          );
                        } else {
                          await provider.updateCategory(
                            existing.id,
                            name: name,
                            icon: selectedIcon,
                            color: selectedColor,
                            type: TransactionType.expense,
                          );
                        }
                        if (!context.mounted) return;
                        AppToast.show(
                          context,
                          existing == null
                              ? 'Category created successfully.'
                              : 'Category updated successfully.',
                          type: AppToastType.success,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.appPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        existing == null ? 'Create Category' : 'Save Changes',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetTabs extends StatelessWidget {
  final int activeTab;
  final ValueChanged<int> onChanged;

  const _BudgetTabs({
    required this.activeTab,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appBorder),
        boxShadow: context.appCardShadow,
      ),
      child: Row(
        children: [
          _TabButton(
            label: 'Set Budget',
            selected: activeTab == 0,
            onTap: () => onChanged(0),
          ),
          _TabButton(
            label: 'Categories',
            selected: activeTab == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? context.appPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : context.appMutedForeground,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _AddBudgetList extends StatelessWidget {
  final List<Category> categories;
  final ValueChanged<Category> onSelect;

  const _AddBudgetList({
    required this.categories,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.appBorder),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        children: [
          for (var index = 0; index < categories.length; index++) ...[
            _AddBudgetCategoryRow(
              category: categories[index],
              onTap: () => onSelect(categories[index]),
            ),
            if (index != categories.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Divider(
                  height: 1,
                  color: context.appBorder,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _CategoryManagerCard extends StatelessWidget {
  final List<Category> categories;
  final VoidCallback onCreate;
  final ValueChanged<Category> onEdit;
  final ValueChanged<Category> onDelete;

  const _CategoryManagerCard({
    required this.categories,
    required this.onCreate,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.appBorder),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Budget Categories',
                  style: TextStyle(
                    color: context.appForeground,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Create, edit, and delete the categories used for budgeting.',
            style: TextStyle(
              color: context.appMutedForeground,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          if (categories.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.appCardAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'No budget categories yet.',
                style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 13,
                ),
              ),
            )
          else
            Column(
              children: [
                for (var index = 0; index < categories.length; index++) ...[
                  _CategoryListRow(
                    category: categories[index],
                    onEdit: () => onEdit(categories[index]),
                    onDelete: () => onDelete(categories[index]),
                  ),
                  if (index != categories.length - 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Divider(
                        height: 1,
                        color: context.appBorder,
                      ),
                    ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryListRow extends StatelessWidget {
  final Category category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryListRow({
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          CategoryIconWidget(category: category, size: 42, iconSize: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: TextStyle(
                    color: context.appForeground,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Used for budgets and expense transactions',
                  style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _CategoryActionButton(
            icon: Icons.edit_outlined,
            color: context.appPrimary,
            onTap: onEdit,
          ),
          const SizedBox(width: 8),
          _CategoryActionButton(
            icon: Icons.delete_outline,
            color: context.appExpense,
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}

class _CategoryActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CategoryActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _AddBudgetCategoryRow extends StatelessWidget {
  final Category category;
  final VoidCallback onTap;

  const _AddBudgetCategoryRow({
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CategoryIconWidget(category: category, size: 42, iconSize: 18),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: TextStyle(
                        color: context.appForeground,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tap to set a monthly budget limit',
                      style: TextStyle(
                        color: context.appMutedForeground,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.appPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: context.appPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final BudgetStatus status;
  final String currency;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _BudgetCard({
    required this.status,
    required this.currency,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final category = getCategoryById(status.budget.categoryId);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.appCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.appBorder),
          boxShadow: context.appCardShadow,
        ),
        child: Column(
          children: [
            Row(
              children: [
                if (category != null)
                  CategoryIconWidget(
                      category: category, size: 42, iconSize: 19),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status.categoryName,
                        style: TextStyle(
                          color: context.appForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      _StatusBadge(status: status.status),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatCurrency(status.spent, currency),
                      style: TextStyle(
                        color: _statusColor(context, status.status),
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'of ${formatCurrency(status.budget.limit, currency)}',
                      style: TextStyle(
                        color: context.appMutedForeground,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ProgressBar(
              percentage: status.percentage.toDouble(),
              status: status.status,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${status.percentage}% used',
                  style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 12,
                  ),
                ),
                Text(
                  status.status == 'over'
                      ? '${formatCurrency(status.spent - status.budget.limit, currency)} over'
                      : '${formatCurrency(status.remaining, currency)} left',
                  style: TextStyle(
                    color: status.status == 'over'
                        ? context.appExpense
                        : context.appMutedForeground,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double percentage;
  final String status;

  const _ProgressBar({required this.percentage, required this.status});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final fill = (percentage.clamp(0, 100) / 100) * constraints.maxWidth;
        return Container(
          height: 8,
          decoration: BoxDecoration(
            color: context.isDarkMode
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: fill,
              decoration: BoxDecoration(
                color: _statusColor(context, status),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final String? extra;

  const _StatusBadge({required this.status, this.extra});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(context, status);
    final label = extra != null
        ? '${_statusLabel(status)} · $extra'
        : _statusLabel(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          style: TextStyle(
            color: context.appMutedForeground,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
      );
}
