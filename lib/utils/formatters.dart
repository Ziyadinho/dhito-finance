import 'package:intl/intl.dart';

String formatCurrency(double amount, String currency) {
  if (currency == 'SOS' || currency == 'SLSH') {
    return '$currency ${NumberFormat('#,##0').format(amount)}';
  }
  try {
    return NumberFormat.currency(symbol: _symbol(currency), decimalDigits: 2).format(amount);
  } catch (_) {
    return '$currency ${amount.toStringAsFixed(2)}';
  }
}

String _symbol(String currency) {
  const map = {
    'USD': '\$', 'EUR': '€', 'GBP': '£', 'KES': 'KES ', 'AED': 'AED ',
    'SAR': 'SAR ', 'TRY': '₺', 'CAD': 'CA\$',
  };
  return map[currency] ?? '$currency ';
}

String formatDate(DateTime date) =>
    DateFormat('MMM d, yyyy').format(date);

String formatShortDate(DateTime date) =>
    DateFormat('MMM d').format(date);

String formatMonthYear(DateTime date) =>
    DateFormat('MMMM yyyy').format(date);

String formatMonthKey(DateTime date) =>
    DateFormat('yyyy-MM').format(date);

String formatTime(int hour, int minute) {
  final dt = DateTime(2000, 1, 1, hour, minute);
  return DateFormat('h:mm a').format(dt);
}

String generateId() =>
    '${DateTime.now().millisecondsSinceEpoch}${(1000 + (DateTime.now().microsecond % 9000)).toString()}';
