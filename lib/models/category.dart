import 'dart:convert';
import 'package:flutter/material.dart';

enum TransactionType { income, expense }

class Category {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final TransactionType type;

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.type,
  });

  Category copyWith({
    String? id,
    String? name,
    IconData? icon,
    Color? color,
    TransactionType? type,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      type: type ?? this.type,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconCodePoint': icon.codePoint,
        'iconFontFamily': icon.fontFamily,
        'iconFontPackage': icon.fontPackage,
        'iconMatchTextDirection': icon.matchTextDirection,
        'color': color.toARGB32(),
        'type': type.name,
      };

  factory Category.fromJson(Map<String, dynamic> json) {
    final type = TransactionType.values.firstWhere(
      (value) => value.name == json['type'],
      orElse: () => TransactionType.expense,
    );

    return Category(
      id: json['id'],
      name: json['name'],
      icon: _iconFromJson(json, type),
      color: Color(json['color'] as int),
      type: type,
    );
  }

  static List<Category> listFromJson(String raw) {
    final list = jsonDecode(raw) as List;
    return list
        .map((item) => Category.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static String listToJson(List<Category> categories) =>
      jsonEncode(categories.map((category) => category.toJson()).toList());
}

IconData _iconFromJson(Map<String, dynamic> json, TransactionType type) {
  final codePoint = json['iconCodePoint'];
  if (codePoint is int) {
    for (final icon in categoryIconOptions) {
      if (icon.codePoint == codePoint &&
          icon.fontFamily == json['iconFontFamily'] &&
          icon.fontPackage == json['iconFontPackage'] &&
          icon.matchTextDirection ==
              (json['iconMatchTextDirection'] as bool? ?? false)) {
        return icon;
      }
    }
  }

  return type == TransactionType.income
      ? Icons.add_circle_outline
      : Icons.more_horiz;
}

const List<Category> defaultExpenseCategories = [
  Category(
      id: 'food',
      name: 'Food & Dining',
      icon: Icons.coffee,
      color: Color(0xFFFB923C),
      type: TransactionType.expense),
  Category(
      id: 'transport',
      name: 'Transport',
      icon: Icons.navigation,
      color: Color(0xFF60A5FA),
      type: TransactionType.expense),
  Category(
      id: 'shopping',
      name: 'Shopping',
      icon: Icons.shopping_bag_outlined,
      color: Color(0xFFF472B6),
      type: TransactionType.expense),
  Category(
      id: 'bills',
      name: 'Bills & Utilities',
      icon: Icons.bolt,
      color: Color(0xFFFCD34D),
      type: TransactionType.expense),
  Category(
      id: 'healthcare',
      name: 'Healthcare',
      icon: Icons.favorite_border,
      color: Color(0xFFF87171),
      type: TransactionType.expense),
  Category(
      id: 'entertainment',
      name: 'Entertainment',
      icon: Icons.movie_outlined,
      color: Color(0xFFA78BFA),
      type: TransactionType.expense),
  Category(
      id: 'education',
      name: 'Education',
      icon: Icons.menu_book_outlined,
      color: Color(0xFF34D399),
      type: TransactionType.expense),
  Category(
      id: 'housing',
      name: 'Housing & Rent',
      icon: Icons.home_outlined,
      color: Color(0xFF94A3B8),
      type: TransactionType.expense),
  Category(
      id: 'travel',
      name: 'Travel',
      icon: Icons.explore_outlined,
      color: Color(0xFF2DD4BF),
      type: TransactionType.expense),
  Category(
      id: 'transfer_out',
      name: 'Transfer Out',
      icon: Icons.arrow_upward,
      color: Color(0xFFFB923C),
      type: TransactionType.expense),
  Category(
      id: 'expense_other',
      name: 'Other',
      icon: Icons.more_horiz,
      color: Color(0xFF94A3B8),
      type: TransactionType.expense),
];

const List<Category> defaultIncomeCategories = [
  Category(
      id: 'salary',
      name: 'Salary',
      icon: Icons.work_outline,
      color: Color(0xFF00D09C),
      type: TransactionType.income),
  Category(
      id: 'freelance',
      name: 'Freelance',
      icon: Icons.computer_outlined,
      color: Color(0xFF4A9EFF),
      type: TransactionType.income),
  Category(
      id: 'investment',
      name: 'Investment',
      icon: Icons.trending_up,
      color: Color(0xFFA78BFA),
      type: TransactionType.income),
  Category(
      id: 'business',
      name: 'Business',
      icon: Icons.bar_chart,
      color: Color(0xFF34D399),
      type: TransactionType.income),
  Category(
      id: 'bonus',
      name: 'Bonus',
      icon: Icons.emoji_events_outlined,
      color: Color(0xFFFCD34D),
      type: TransactionType.income),
  Category(
      id: 'transfer_in',
      name: 'Transfer In',
      icon: Icons.arrow_downward,
      color: Color(0xFF2DD4BF),
      type: TransactionType.income),
  Category(
      id: 'gift',
      name: 'Gift',
      icon: Icons.card_giftcard_outlined,
      color: Color(0xFFF9A8D4),
      type: TransactionType.income),
  Category(
      id: 'income_other',
      name: 'Other',
      icon: Icons.add_circle_outline,
      color: Color(0xFF94A3B8),
      type: TransactionType.income),
];

const List<IconData> categoryIconOptions = [
  Icons.coffee,
  Icons.navigation,
  Icons.shopping_bag_outlined,
  Icons.bolt,
  Icons.favorite_border,
  Icons.movie_outlined,
  Icons.menu_book_outlined,
  Icons.home_outlined,
  Icons.explore_outlined,
  Icons.arrow_upward,
  Icons.more_horiz,
  Icons.work_outline,
  Icons.computer_outlined,
  Icons.trending_up,
  Icons.bar_chart,
  Icons.emoji_events_outlined,
  Icons.arrow_downward,
  Icons.card_giftcard_outlined,
  Icons.restaurant_outlined,
  Icons.directions_car_outlined,
  Icons.receipt_long_outlined,
  Icons.local_hospital_outlined,
  Icons.school_outlined,
  Icons.flight_takeoff_outlined,
  Icons.sports_esports_outlined,
  Icons.phone_android_outlined,
];

const List<Color> categoryColorOptions = [
  Color(0xFFFB923C),
  Color(0xFF60A5FA),
  Color(0xFFF472B6),
  Color(0xFFFCD34D),
  Color(0xFFF87171),
  Color(0xFFA78BFA),
  Color(0xFF34D399),
  Color(0xFF94A3B8),
  Color(0xFF2DD4BF),
  Color(0xFF00D09C),
  Color(0xFF4A9EFF),
  Color(0xFFE879F9),
];

List<Category> _activeCategories = [
  ...defaultIncomeCategories,
  ...defaultExpenseCategories,
];

List<Category> get incomeCategories => _activeCategories
    .where((category) => category.type == TransactionType.income)
    .toList();

List<Category> get expenseCategories => _activeCategories
    .where((category) => category.type == TransactionType.expense)
    .toList();

List<Category> get allCategories => List.unmodifiable(_activeCategories);

void setActiveCategories(List<Category> categories) {
  _activeCategories = List.unmodifiable(categories);
}

Category? getCategoryById(String id) {
  try {
    return _activeCategories.firstWhere((category) => category.id == id);
  } catch (_) {
    return null;
  }
}
