import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../models/account.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_toast.dart';

class AddAccountScreen extends StatefulWidget {
  const AddAccountScreen({super.key});

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  AccountType _type = AccountType.cash;
  Color _color = accountColors.first;
  bool _saving = false;

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      AppToast.show(
        context,
        'Account name is required.',
        type: AppToastType.error,
      );
      return;
    }
    setState(() => _saving = true);
    final balance =
        double.tryParse(_balanceController.text.replaceAll(',', '')) ?? 0;
    await context.read<FinanceProvider>().addAccount(Account(
          id: generateId(),
          name: _nameController.text.trim(),
          type: _type,
          initialBalance: balance,
          color: _color,
        ));
    if (mounted) {
      AppToast.show(
        context,
        'Account created successfully.',
        type: AppToastType.success,
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
          title: const Text('Add Account'),
          backgroundColor: context.appBackground,
          elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              style: TextStyle(color: context.appForeground),
              decoration: InputDecoration(
                  hintText: 'Account name',
                  prefixIcon: Icon(Icons.label_outline,
                      color: context.appMutedForeground)),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _balanceController,
              style: TextStyle(color: context.appForeground),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  hintText: 'Initial balance (optional)',
                  prefixIcon: Icon(Icons.attach_money,
                      color: context.appMutedForeground)),
            ),
            const SizedBox(height: 24),
            Text('ACCOUNT TYPE',
                style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AccountType.values.map((t) {
                final sel = t == _type;
                return GestureDetector(
                  onTap: () => setState(() => _type = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: sel
                          ? context.appPrimary.withValues(alpha: 0.15)
                          : context.appCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: sel ? context.appPrimary : context.appBorder),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(t.icon,
                          size: 16,
                          color: sel
                              ? context.appPrimary
                              : context.appMutedForeground),
                      const SizedBox(width: 6),
                      Text(t.label,
                          style: TextStyle(
                              color: sel
                                  ? context.appPrimary
                                  : context.appMutedForeground,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                    ]),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text('COLOR',
                style: TextStyle(
                    color: context.appMutedForeground,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: accountColors.map((c) {
                final sel = c == _color;
                return GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: sel
                          ? Border.all(color: Colors.white, width: 3)
                          : null,
                    ),
                    child: sel
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
        child: ElevatedButton(
          onPressed: _saving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: context.appPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Text(_saving ? 'Saving...' : 'Add Account',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
