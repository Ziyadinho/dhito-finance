import 'dart:convert';

String _readString(dynamic value, String fallback) {
  if (value is String && value.trim().isNotEmpty) {
    return value;
  }
  return fallback;
}

bool _readBool(dynamic value, bool fallback) {
  return value is bool ? value : fallback;
}

int _readInt(dynamic value, int fallback) {
  return value is int ? value : fallback;
}

class UserProfile {
  final String name;
  final String email;
  final bool hasCompletedOnboarding;
  final bool biometricEnabled;
  final String currency;
  final bool notificationsEnabled;
  final int reminderHour;
  final int reminderMinute;
  final String themeMode;

  const UserProfile({
    required this.name,
    required this.email,
    this.hasCompletedOnboarding = false,
    this.biometricEnabled = false,
    this.currency = 'USD',
    this.notificationsEnabled = false,
    this.reminderHour = 21,
    this.reminderMinute = 0,
    this.themeMode = 'system',
  });

  UserProfile copyWith({
    String? name,
    String? email,
    bool? hasCompletedOnboarding,
    bool? biometricEnabled,
    String? currency,
    bool? notificationsEnabled,
    int? reminderHour,
    int? reminderMinute,
    String? themeMode,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      hasCompletedOnboarding: hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      currency: currency ?? this.currency,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  String get avatarLetter => name.isNotEmpty ? name[0].toUpperCase() : '?';

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'hasCompletedOnboarding': hasCompletedOnboarding,
    'biometricEnabled': biometricEnabled,
    'currency': currency,
    'notificationsEnabled': notificationsEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'themeMode': themeMode,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: _readString(json['name'], ''),
    email: _readString(json['email'], ''),
    hasCompletedOnboarding:
        _readBool(json['hasCompletedOnboarding'], false),
    biometricEnabled: _readBool(json['biometricEnabled'], false),
    currency: _readString(json['currency'], 'USD'),
    notificationsEnabled: _readBool(json['notificationsEnabled'], false),
    reminderHour: _readInt(json['reminderHour'], 21),
    reminderMinute: _readInt(json['reminderMinute'], 0),
    themeMode: _readString(json['themeMode'], 'system'),
  );

  factory UserProfile.fromJsonString(String raw) =>
      UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);

  String toJsonString() => jsonEncode(toJson());
}

const List<String> supportedCurrencies = [
  'USD', 'EUR', 'GBP', 'SOS', 'SLSH', 'KES', 'AED', 'SAR', 'TRY', 'CAD',
];

const Map<String, String> currencyLabels = {
  'USD': 'US Dollar (\$)',
  'EUR': 'Euro (€)',
  'GBP': 'British Pound (£)',
  'SOS': 'Somali Shilling (SOS)',
  'SLSH': 'Somaliland Shilling (SLSH)',
  'KES': 'Kenyan Shilling (KES)',
  'AED': 'UAE Dirham (AED)',
  'SAR': 'Saudi Riyal (SAR)',
  'TRY': 'Turkish Lira (TRY)',
  'CAD': 'Canadian Dollar (CAD)',
};

const Map<String, String> themeModeLabels = {
  'system': 'System Default',
  'dark': 'Dark Mode',
  'light': 'Light Mode',
};
