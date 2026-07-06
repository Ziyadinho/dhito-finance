import 'dart:convert';
import 'package:flutter/material.dart';

enum AccountType { cash, mobileMoney, bank, savings, credit, other }

extension AccountTypeExtension on AccountType {
  String get label {
    switch (this) {
      case AccountType.cash: return 'Cash';
      case AccountType.mobileMoney: return 'Mobile Money';
      case AccountType.bank: return 'Bank Account';
      case AccountType.savings: return 'Savings';
      case AccountType.credit: return 'Credit Card';
      case AccountType.other: return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case AccountType.cash: return Icons.attach_money;
      case AccountType.mobileMoney: return Icons.smartphone;
      case AccountType.bank: return Icons.account_balance;
      case AccountType.savings: return Icons.savings_outlined;
      case AccountType.credit: return Icons.credit_card;
      case AccountType.other: return Icons.account_balance_wallet_outlined;
    }
  }
}

class Account {
  final String id;
  final String name;
  final AccountType type;
  final double initialBalance;
  final String currency;
  final Color color;
  final String? provider;
  final DateTime createdAt;

  Account({
    required this.id,
    required this.name,
    required this.type,
    this.initialBalance = 0,
    this.currency = 'USD',
    required this.color,
    this.provider,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Account copyWith({
    String? id,
    String? name,
    AccountType? type,
    double? initialBalance,
    String? currency,
    Color? color,
    String? provider,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      currency: currency ?? this.currency,
      color: color ?? this.color,
      provider: provider ?? this.provider,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'initialBalance': initialBalance,
    'currency': currency,
    'color': color.toARGB32(),
    'provider': provider,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'],
    name: json['name'],
    type: AccountType.values.firstWhere((e) => e.name == json['type'], orElse: () => AccountType.cash),
    initialBalance: (json['initialBalance'] as num).toDouble(),
    currency: json['currency'] ?? 'USD',
    color: Color(json['color'] as int),
    provider: json['provider'],
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
  );

  static List<Account> listFromJson(String raw) {
    final list = jsonDecode(raw) as List;
    return list.map((e) => Account.fromJson(e as Map<String, dynamic>)).toList();
  }

  static String listToJson(List<Account> accounts) =>
      jsonEncode(accounts.map((a) => a.toJson()).toList());
}

const List<Color> accountColors = [
  Color(0xFF4A9EFF), Color(0xFF00D09C), Color(0xFFFF6B6B), Color(0xFFA78BFA),
  Color(0xFFFCD34D), Color(0xFFF472B6), Color(0xFF34D399), Color(0xFFFB923C),
  Color(0xFF2DD4BF), Color(0xFF60A5FA), Color(0xFFE63946), Color(0xFF2A9D8F),
];
