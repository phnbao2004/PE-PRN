import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/expense_model.dart';
import '../services/expense_service.dart';
import '../services/storage_service.dart';
import '../utils/date_formatter.dart';
import '../utils/error_handler.dart';

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider(this._service, this._storageService);

  final ExpenseService _service;
  final StorageService _storageService;
  static const Uuid _uuid = Uuid();
  List<ExpenseModel> _expenses = <ExpenseModel>[];
  DateTime _selectedMonth = DateFormatter.firstDay(DateTime.now());
  String? _selectedCategoryId;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  final Map<String, String> _signedUrls = <String, String>{};

  List<ExpenseModel> get expenses => List.unmodifiable(_expenses);
  DateTime get selectedMonth => _selectedMonth;
  String? get selectedCategoryId => _selectedCategoryId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  String? signedUrlFor(String expenseId) => _signedUrls[expenseId];

  Future<void> load({
    DateTime? month,
    String? categoryId,
    bool updateFilter = false,
  }) async {
    if (month != null) _selectedMonth = DateFormatter.firstDay(month);
    if (updateFilter) _selectedCategoryId = categoryId;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _expenses = await _service.fetchForMonth(
        _selectedMonth,
        categoryId: _selectedCategoryId,
      );
      await _refreshSignedUrls(_expenses);
    } catch (error) {
      _error = ErrorHandler.message(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> create({
    required String title,
    required double amount,
    required DateTime date,
    String? categoryId,
    String? note,
    XFile? receipt,
  }) async {
    if (_isSaving) return false;
    _setSaving(true);
    final id = _uuid.v4();
    String? uploadedPath;
    try {
      if (receipt != null) {
        uploadedPath = await _storageService.uploadReceipt(
          image: receipt,
          expenseId: id,
        );
      }
      await _service.create(
        ExpenseModel(
          id: id,
          userId: _service.currentUserId,
          categoryId: categoryId,
          title: title,
          amount: amount,
          expenseDate: date,
          note: note,
          receiptImagePath: uploadedPath,
        ),
      );
      _error = null;
      await load();
      return true;
    } catch (error) {
      if (uploadedPath != null) {
        try {
          await _storageService.deleteReceipt(uploadedPath);
        } catch (_) {}
      }
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  Future<bool> update({
    required ExpenseModel expense,
    required String title,
    required double amount,
    required DateTime date,
    String? categoryId,
    String? note,
    XFile? newReceipt,
    bool removeReceipt = false,
  }) async {
    if (_isSaving) return false;
    _setSaving(true);
    String? uploadedPath;
    try {
      if (newReceipt != null) {
        uploadedPath = await _storageService.uploadReceipt(
          image: newReceipt,
          expenseId: expense.id,
        );
      }
      final receiptPath =
          uploadedPath ?? (removeReceipt ? null : expense.receiptImagePath);
      await _service.update(
        ExpenseModel(
          id: expense.id,
          userId: expense.userId,
          categoryId: categoryId,
          title: title,
          amount: amount,
          expenseDate: date,
          note: note,
          receiptImagePath: receiptPath,
        ),
      );
      if ((uploadedPath != null || removeReceipt) &&
          expense.receiptImagePath != null) {
        try {
          await _storageService.deleteReceipt(expense.receiptImagePath);
        } catch (_) {}
      }
      _signedUrls.remove(expense.id);
      _error = null;
      await load();
      return true;
    } catch (error) {
      if (uploadedPath != null) {
        try {
          await _storageService.deleteReceipt(uploadedPath);
        } catch (_) {}
      }
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  Future<bool> delete(ExpenseModel expense) async {
    if (_isSaving) return false;
    _setSaving(true);
    try {
      await _service.delete(expense.id);
      try {
        await _storageService.deleteReceipt(expense.receiptImagePath);
      } catch (_) {}
      _expenses = _expenses.where((item) => item.id != expense.id).toList();
      _signedUrls.remove(expense.id);
      _error = null;
      return true;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  Future<void> refreshSignedUrl(ExpenseModel expense) async {
    final path = expense.receiptImagePath;
    if (path == null) return;
    try {
      _signedUrls[expense.id] = await _storageService.createSignedUrl(path);
      notifyListeners();
    } catch (error) {
      _signedUrls.remove(expense.id);
      _error = ErrorHandler.message(error);
      notifyListeners();
    }
  }

  Future<void> _refreshSignedUrls(List<ExpenseModel> items) async {
    _signedUrls.clear();
    await Future.wait(
      items.map((expense) async {
        final path = expense.receiptImagePath;
        if (path == null) return;
        try {
          _signedUrls[expense.id] = await _storageService.createSignedUrl(path);
        } catch (_) {
          _signedUrls.remove(expense.id);
        }
      }),
    );
  }

  void clear() {
    _expenses = <ExpenseModel>[];
    _signedUrls.clear();
    _selectedCategoryId = null;
    _selectedMonth = DateFormatter.firstDay(DateTime.now());
    _error = null;
    notifyListeners();
  }

  void _setSaving(bool value) {
    _isSaving = value;
    notifyListeners();
  }
}
