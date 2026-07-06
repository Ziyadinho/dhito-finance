import 'dart:convert';
import 'category.dart';

class Transaction {
  final String id;
  final TransactionType type;
  final double amount;
  final String categoryId;
  final String accountId;
  final String description;
  final DateTime date;
  final DateTime createdAt;

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    this.description = '',
    required this.date,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'amount': amount,
    'categoryId': categoryId,
    'accountId': accountId,
    'description': description,
    'date': date.toIso8601String().split('T')[0],
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    id: json['id'],
    type: TransactionType.values.firstWhere((e) => e.name == json['type']),
    amount: (json['amount'] as num).toDouble(),
    categoryId: json['categoryId'],
    accountId: json['accountId'],
    description: json['description'] ?? '',
    date: DateTime.parse(json['date']),
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
  );

  static List<Transaction> listFromJson(String raw) {
    final list = jsonDecode(raw) as List;
    return list.map((e) => Transaction.fromJson(e as Map<String, dynamic>)).toList();
  }

  static String listToJson(List<Transaction> txns) =>
      jsonEncode(txns.map((t) => t.toJson()).toList());
}
