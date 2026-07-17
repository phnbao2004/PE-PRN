import 'package:flutter/material.dart';

import '../models/budget_model.dart';
import '../models/expense_model.dart';
import '../models/spending_report_model.dart';
import '../services/budget_service.dart';
import '../services/expense_service.dart';
import '../utils/date_formatter.dart';
import '../utils/error_handler.dart';

class ReportProvider extends ChangeNotifier {
  ReportProvider(this._expenseService, this._budgetService);

  final ExpenseService _expenseService;
  final BudgetService _budgetService;
  DateTime _selectedMonth = DateFormatter.firstDay(DateTime.now());
  SpendingReportModel? _report;
  bool _isLoading = false;
  String? _error;

  DateTime get selectedMonth => _selectedMonth;
  SpendingReportModel? get report => _report;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load(DateTime month) async {
    _selectedMonth = DateFormatter.firstDay(month);
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final expensesFuture = _expenseService.fetchForMonth(_selectedMonth);
      final budgetFuture = _budgetService.fetchForMonth(_selectedMonth);
      final List<ExpenseModel> expenses = await expensesFuture;
      final BudgetModel? budget = await budgetFuture;
      final grouped = <String, _MutableSpending>{};
      for (final expense in expenses) {
        final key = expense.categoryId ?? 'uncategorized';
        final item = grouped.putIfAbsent(
          key,
          () => _MutableSpending(
            categoryId: expense.categoryId,
            name: expense.category?.name ?? 'Uncategorized',
            color: expense.category?.displayColor ?? Colors.blueGrey,
          ),
        );
        item.amount += expense.amount;
      }
      final byCategory =
          grouped.values
              .map(
                (item) => CategorySpending(
                  categoryId: item.categoryId,
                  name: item.name,
                  amount: item.amount,
                  color: item.color,
                ),
              )
              .toList()
            ..sort((a, b) => b.amount.compareTo(a.amount));
      final total = expenses.fold<double>(
        0,
        (sum, expense) => sum + expense.amount,
      );
      _report = SpendingReportModel(
        month: _selectedMonth,
        totalSpending: total,
        budget: budget?.amount,
        byCategory: byCategory,
      );
    } catch (error) {
      _error = ErrorHandler.message(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _report = null;
    _error = null;
    notifyListeners();
  }
}

class _MutableSpending {
  _MutableSpending({
    required this.categoryId,
    required this.name,
    required this.color,
  });

  final String? categoryId;
  final String name;
  final Color color;
  double amount = 0;
}
