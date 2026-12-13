import 'package:intl/intl.dart';

class CurrencyFormatter {
  const CurrencyFormatter._();

  static String format(double amount, String currency, {bool showSign = false}) {
    final absVal = amount.abs();
    final isWhole = (absVal - absVal.roundToDouble()).abs() < 0.005;
    final formatted = NumberFormat(isWhole ? '#,##0' : '#,##0.00').format(absVal);
    final sign = amount < -0.005
        ? '-'
        : (showSign && amount > 0.005 ? '+' : '');
    return '$sign$formatted $currency';
  }
}
