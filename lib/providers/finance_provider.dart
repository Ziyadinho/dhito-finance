import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../providers/user_provider.dart';
import '../services/cloud_store.dart';
import '../utils/formatters.dart';

const _txnKey = 'finance_transactions_v2';
const _accKey = 'finance_accounts_v2';

class AccountBalance {
  final Account account;
  final double currentBalance;
  final double totalIncome;
  final double totalExpenses;

  AccountBalance({
    required this.account,
    required this.currentBalance,
    required this.totalIncome,
    required this.totalExpenses,
  });
}

class FinanceProvider extends ChangeNotifier {
  final bool _firebaseAvailable;
  List<Transaction> _transactions = [];
  List<Account> _accounts = [];
  bool _isLoading = true;
  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _cloudSubscription;

  List<Transaction> get transactions => _transactions;
  List<Account> get accounts => _accounts;
  bool get isLoading => _isLoading;

  FinanceProvider({required bool firebaseAvailable})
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
    final txnRaw = prefs.getString(_txnKey);
    final accRaw = prefs.getString(_accKey);
    try {
      if (txnRaw != null) {
        _transactions = Transaction.listFromJson(txnRaw);
      }
    } catch (_) {
      _transactions = [];
      await prefs.remove(_txnKey);
    }
    try {
      if (accRaw != null) {
        _accounts = Account.listFromJson(accRaw);
      }
    } catch (_) {
      _accounts = [];
      await prefs.remove(_accKey);
    }
    if (_accounts.isEmpty) {
      _accounts = [_defaultCashAccount()];
    }
    _isLoading = false;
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

    _isLoading = true;
    notifyListeners();

    try {
      final ref = CloudStore.financeDoc(uid);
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
          debugPrint('Finance cloud subscription failed: $error');
          unawaited(_bindCloud(null));
        },
      );
    } catch (error) {
      debugPrint('Finance cloud sync failed: $error');
      _uid = null;
      await _load();
      return;
    }

    _isLoading = false;
    notifyListeners();
  }

  Account _defaultCashAccount() => Account(
        id: 'cash-default',
        name: 'Cash',
        type: AccountType.cash,
        color: const Color(0xFF00D09C),
      );

  Map<String, dynamic> _serializeState() => {
        'transactions':
            _transactions.map((transaction) => transaction.toJson()).toList(),
        'accounts': _accounts.map((account) => account.toJson()).toList(),
      };

  Future<void> _applyCloudState(Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }

    final transactionList = (data['transactions'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Transaction.fromJson(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final accountList = (data['accounts'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Account.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    _transactions = transactionList;
    _accounts = accountList.isEmpty ? [_defaultCashAccount()] : accountList;
    await _saveTxns();
    await _saveAccounts();
  }

  Future<void> _saveTxns() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_txnKey, Transaction.listToJson(_transactions));
  }

  Future<void> _saveAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accKey, Account.listToJson(_accounts));
  }

  Future<void> _persist() async {
    await _saveTxns();
    await _saveAccounts();
    if (_firebaseAvailable && _uid != null) {
      try {
        await CloudStore.financeDoc(_uid!).set(_serializeState());
      } catch (error) {
        debugPrint('Finance cloud write failed: $error');
      }
    }
  }

  Future<void> addTransaction({
    required TransactionType type,
    required double amount,
    required String categoryId,
    required String accountId,
    String description = '',
    required DateTime date,
  }) async {
    final txn = Transaction(
      id: generateId(),
      type: type,
      amount: amount,
      categoryId: categoryId,
      accountId: accountId,
      description: description,
      date: date,
    );
    _transactions = [txn, ..._transactions];
    notifyListeners();
    await _persist();
  }

  Future<void> deleteTransaction(String id) async {
    _transactions = _transactions.where((t) => t.id != id).toList();
    notifyListeners();
    await _persist();
  }

  bool hasTransactionsForCategory(String categoryId) {
    return _transactions
        .any((transaction) => transaction.categoryId == categoryId);
  }

  Future<void> addAccount(Account account) async {
    _accounts = [..._accounts, account];
    notifyListeners();
    await _persist();
  }

  Future<void> reorderAccounts(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _accounts.length ||
        newIndex < 0 ||
        newIndex > _accounts.length) {
      return;
    }

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final updated = [..._accounts];
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);
    _accounts = updated;
    notifyListeners();
    await _persist();
  }

  Future<void> updateAccount(String id, Account updated) async {
    _accounts = _accounts.map((a) => a.id == id ? updated : a).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> deleteAccount(String id) async {
    _accounts = _accounts.where((a) => a.id != id).toList();
    _transactions = _transactions.where((t) => t.accountId != id).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> clearAllData() async {
    _transactions = [];
    _accounts = [_defaultCashAccount()];
    notifyListeners();
    await _persist();
  }

  List<AccountBalance> getAccountBalances() {
    return _accounts.map((acc) {
      final accTxns = _transactions.where((t) => t.accountId == acc.id);
      final income = accTxns
          .where((t) => t.type == TransactionType.income)
          .fold(0.0, (s, t) => s + t.amount);
      final expenses = accTxns
          .where((t) => t.type == TransactionType.expense)
          .fold(0.0, (s, t) => s + t.amount);
      return AccountBalance(
        account: acc,
        currentBalance: acc.initialBalance + income - expenses,
        totalIncome: income,
        totalExpenses: expenses,
      );
    }).toList();
  }

  double getTotalBalance() =>
      getAccountBalances().fold(0.0, (s, a) => s + a.currentBalance);

  List<Transaction> getTransactionsForPeriod(DateTime start, DateTime end,
      {String? accountId}) {
    return _transactions.where((t) {
      final inRange = !t.date.isBefore(start) && !t.date.isAfter(end);
      if (accountId != null) return inRange && t.accountId == accountId;
      return inRange;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Map<String, double> getCategorySpending({DateTime? start, DateTime? end}) {
    var txns = _transactions.where((t) => t.type == TransactionType.expense);
    if (start != null && end != null) {
      txns = txns.where((t) => !t.date.isBefore(start) && !t.date.isAfter(end));
    }
    final map = <String, double>{};
    for (final t in txns) {
      map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
    }
    return map;
  }

  Map<String, double> getThisMonthCategorySpending() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    return getCategorySpending(start: start, end: end);
  }

  ({double income, double expenses}) getPeriodTotals(
      DateTime start, DateTime end) {
    final txns = getTransactionsForPeriod(start, end);
    final income = txns
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expenses = txns
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    return (income: income, expenses: expenses);
  }
}
