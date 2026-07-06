import 'dart:convert';

class Budget {
  final String categoryId;
  final double limit;

  const Budget({required this.categoryId, required this.limit});

  Map<String, dynamic> toJson() => {'categoryId': categoryId, 'limit': limit};

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
    categoryId: json['categoryId'],
    limit: (json['limit'] as num).toDouble(),
  );

  static List<Budget> listFromJson(String raw) {
    final list = jsonDecode(raw) as List;
    return list.map((e) => Budget.fromJson(e as Map<String, dynamic>)).toList();
  }

  static String listToJson(List<Budget> budgets) =>
      jsonEncode(budgets.map((b) => b.toJson()).toList());
}

class BudgetStatus {
  final Budget budget;
  final String categoryName;
  final double spent;
  final double remaining;
  final int percentage;
  final String status; // 'ok', 'warning', 'over'

  BudgetStatus({
    required this.budget,
    required this.categoryName,
    required this.spent,
    required this.remaining,
    required this.percentage,
    required this.status,
  });
}
