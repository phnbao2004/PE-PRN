import 'package:intl/intl.dart';

abstract final class CurrencyFormatter {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );

  static final NumberFormat _input = NumberFormat('#,##0.##', 'en_US');

  static String format(num value) => _currency.format(value);

  static String input(num value) => _input.format(value);
}
