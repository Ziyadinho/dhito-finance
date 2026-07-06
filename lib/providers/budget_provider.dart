import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../providers/user_provider.dart';
import '../services/cloud_store.dart';

const _budgetKey = 'finance_budgets_v1';

class BudgetProvider extends ChangeNotifier {
  final bool _firebaseAvailable;
  List<Budget> _budgets = [];
  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _cloudSubscription;

  List<Budget> get budgets => _budgets;

  BudgetProvider({required bool firebaseAvailable})
      : _firebaseAvailable = firebaseAvailable {
    _load();
  }

  @override
  void dispose() {
    _cloudSubscription?.cancel();
    super.dispose();
  }

  void bindUser(UserProvider userProvider) {
    final nextUid = userProvider.isCloudSyncEnabled ? userProvider.uid : null;
    if (_uid == nextUid) {
      return;
    }
    _bindCloud(nextUid);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_budgetKey);
    if (raw != null) _budgets = Budget.listFromJson(raw);
    notifyListeners();
  }

  Future<void> _bindCloud(String? uid) async {
    await _cloudSubscription?.cancel();
    _cloudSubscription = null;
    _uid = uid;

    if (!_firebaseAvailable || uid == null) {
      await _load();
      return;
    }

    try {
      final ref = CloudStore.budgetsDoc(uid);
      final snapshot = await ref.get();
      if (!snapshot.exists) {
        await ref.set(_serializeState());
      } else {
        await _applyCloudState(snapshot.data());
      }

      _cloudSubscription = ref.snapshots().listen(
        (doc) async {
          await _applyCloudState(doc.data());
          notifyListeners();
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Budget cloud subscription failed: $error');
          unawaited(_bindCloud(null));
        },
      );
    } catch (error) {
      debugPrint('Budget cloud sync failed: $error');
      _uid = null;
      await _load();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_budgetKey, Budget.listToJson(_budgets));
  }

  Map<String, dynamic> _serializeState() => {
        'budgets': _budgets.map((budget) => budget.toJson()).toList(),
      };

  Future<void> _applyCloudState(Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }
    _budgets = (data['budgets'] as List<dynamic>? ?? [])
        .map((item) => Budget.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    await _save();
  }

  Future<void> _persist() async {
    await _save();
    if (_firebaseAvailable && _uid != null) {
      try {
        await CloudStore.budgetsDoc(_uid!).set(_serializeState());
      } catch (error) {
        debugPrint('Budget cloud write failed: $error');
      }
    }
  }

  Future<void> setBudget(String categoryId, double limit) async {
    _budgets = [
      ..._budgets.where((b) => b.categoryId != categoryId),
      if (limit > 0) Budget(categoryId: categoryId, limit: limit),
    ];
    notifyListeners();
    await _persist();
  }

  Future<void> removeBudget(String categoryId) async {
    _budgets = _budgets.where((b) => b.categoryId != categoryId).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> removeBudgetsForMissingCategories(
      List<String> validCategoryIds) async {
    final validIds = validCategoryIds.toSet();
    final filtered = _budgets
        .where((budget) => validIds.contains(budget.categoryId))
        .toList();
    if (filtered.length == _budgets.length) {
      return;
    }
    _budgets = filtered;
    notifyListeners();
    await _persist();
  }

  Map<String, double> _getThisMonthSpending(List<Transaction> transactions) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    final map = <String, double>{};
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      if (t.date.isBefore(start) || t.date.isAfter(end)) continue;
      map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
    }
    return map;
  }

  List<BudgetStatus> getCurrentMonthStatus(List<Transaction> transactions) {
    final spending = _getThisMonthSpending(transactions);
    return _budgets
        .map((b) {
          final cat = getCategoryById(b.categoryId);
          if (cat == null) return null;
          final spent = spending[b.categoryId] ?? 0.0;
          final pct = b.limit > 0 ? ((spent / b.limit) * 100).round() : 0;
          final status = pct >= 100
              ? 'over'
              : pct >= 80
                  ? 'warning'
                  : 'ok';
          return BudgetStatus(
            budget: b,
            categoryName: cat.name,
            spent: spent,
            remaining: (b.limit - spent).clamp(0, double.infinity),
            percentage: pct,
            status: status,
          );
        })
        .whereType<BudgetStatus>()
        .toList();
  }

  // Returns 'over', 'warning', or null
  String? checkBudgetAlert(
      String categoryId, double addedAmount, List<Transaction> transactions) {
    final budget = _budgets.firstWhere(
      (b) => b.categoryId == categoryId,
      orElse: () => const Budget(categoryId: '', limit: 0),
    );
    if (budget.categoryId.isEmpty) return null;

    final spending = _getThisMonthSpending(transactions);
    final prevSpent = spending[categoryId] ?? 0.0;
    final newSpent = prevSpent + addedAmount;
    final prevPct = budget.limit > 0 ? (prevSpent / budget.limit) * 100 : 0.0;
    final newPct = budget.limit > 0 ? (newSpent / budget.limit) * 100 : 0.0;

    if (newPct >= 100 && prevPct < 100) return 'over';
    if (newPct >= 80 && prevPct < 80) return 'warning';
    return null;
  }

  double getSpentForCategory(
      String categoryId, List<Transaction> transactions) {
    final spending = _getThisMonthSpending(transactions);
    return spending[categoryId] ?? 0.0;
  }
}
