import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static final DateFormat _display = DateFormat('MMM d, yyyy');
  static final DateFormat _month = DateFormat('MMMM yyyy');
  static final DateFormat _database = DateFormat('yyyy-MM-dd');

  static String display(DateTime value) => _display.format(value.toLocal());
  static String month(DateTime value) => _month.format(value.toLocal());
  static String database(DateTime value) => _database.format(value);

  static DateTime firstDay(DateTime value) => DateTime(value.year, value.month);

  static DateTime firstDayOfNextMonth(DateTime value) => value.month == 12
      ? DateTime(value.year + 1)
      : DateTime(value.year, value.month + 1);
}
