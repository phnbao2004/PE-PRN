import 'package:flutter/foundation.dart';

import '../models/budget_model.dart';
import '../models/expense_model.dart';
import '../services/budget_service.dart';
import '../services/expense_service.dart';
import '../utils/date_formatter.dart';
import '../utils/error_handler.dart';

class BudgetProvider extends ChangeNotifier {
  BudgetProvider(this._budgetService, this._expenseService);

  final BudgetService _budgetService;
  final ExpenseService _expenseService;
  DateTime _selectedMonth = DateFormatter.firstDay(DateTime.now());
  BudgetModel? _budget;
  double _totalSpending = 0;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  DateTime get selectedMonth => _selectedMonth;
  BudgetModel? get budget => _budget;
  double get totalSpending => _totalSpending;
  double? get remaining =>
      _budget == null ? null : _budget!.amount - _totalSpending;
  double get percentageUsed => _budget == null || _budget!.amount <= 0
      ? 0
      : _totalSpending / _budget!.amount;
  bool get isOverBudget => remaining != null && remaining! < 0;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> load(DateTime month) async {
    _selectedMonth = DateFormatter.firstDay(month);
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final budgetFuture = _budgetService.fetchForMonth(_selectedMonth);
      final expensesFuture = _expenseService.fetchForMonth(_selectedMonth);
      _budget = await budgetFuture;
      final List<ExpenseModel> expenses = await expensesFuture;
      _totalSpending = expenses.fold<double>(
        0,
        (sum, item) => sum + item.amount,
      );
    } catch (error) {
      _error = ErrorHandler.message(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> save(double amount) async {
    if (_isSaving) return false;
    _isSaving = true;
    notifyListeners();
    try {
      _budget = await _budgetService.upsert(_selectedMonth, amount);
      _error = null;
      return true;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clear() {
    _budget = null;
    _totalSpending = 0;
    _error = null;
    notifyListeners();
  }
}
