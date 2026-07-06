import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/category.dart';
import '../providers/user_provider.dart';
import '../services/cloud_store.dart';
import '../utils/formatters.dart';

const _categoryKey = 'finance_categories_v1';

class CategoryProvider extends ChangeNotifier {
  final bool _firebaseAvailable;
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _cloudSubscription;

  List<Category> get categories => _categories;
  List<Category> get expenseCategories => _categories
      .where((category) => category.type == TransactionType.expense)
      .toList();
  List<Category> get incomeCategories => _categories
      .where((category) => category.type == TransactionType.income)
      .toList();
  bool get isLoading => _isLoading;

  CategoryProvider({required bool firebaseAvailable})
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
    final raw = prefs.getString(_categoryKey);
    try {
      _categories = raw != null
          ? Category.listFromJson(raw)
          : [...defaultIncomeCategories, ...defaultExpenseCategories];
    } catch (_) {
      _categories = [...defaultIncomeCategories, ...defaultExpenseCategories];
      await prefs.remove(_categoryKey);
    }
    setActiveCategories(_categories);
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
      final ref = CloudStore.categoriesDoc(uid);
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
          debugPrint('Category cloud subscription failed: $error');
          unawaited(_bindCloud(null));
        },
      );
    } catch (error) {
      debugPrint('Category cloud sync failed: $error');
      _uid = null;
      await _load();
      return;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_categoryKey, Category.listToJson(_categories));
    setActiveCategories(_categories);
  }

  Map<String, dynamic> _serializeState() => {
        'categories': _categories.map((category) => category.toJson()).toList(),
      };

  Future<void> _applyCloudState(Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }
    _categories = (data['categories'] as List<dynamic>? ?? [])
        .map(
            (item) => Category.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    if (_categories.isEmpty) {
      _categories = [...defaultIncomeCategories, ...defaultExpenseCategories];
    }
    await _save();
  }

  Future<void> _persist() async {
    await _save();
    if (_firebaseAvailable && _uid != null) {
      try {
        await CloudStore.categoriesDoc(_uid!).set(_serializeState());
      } catch (error) {
        debugPrint('Category cloud write failed: $error');
      }
    }
  }

  Future<void> addCategory({
    required String name,
    required IconData icon,
    required Color color,
    required TransactionType type,
  }) async {
    final category = Category(
      id: 'cat_${generateId()}',
      name: name.trim(),
      icon: icon,
      color: color,
      type: type,
    );
    _categories = [..._categories, category];
    notifyListeners();
    await _persist();
  }

  Future<void> updateCategory(
    String id, {
    required String name,
    required IconData icon,
    required Color color,
    required TransactionType type,
  }) async {
    _categories = _categories.map((category) {
      if (category.id != id) {
        return category;
      }
      return category.copyWith(
        name: name.trim(),
        icon: icon,
        color: color,
        type: type,
      );
    }).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> deleteCategory(String id) async {
    _categories = _categories.where((category) => category.id != id).toList();
    notifyListeners();
    await _persist();
  }
}
