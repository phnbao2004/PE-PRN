import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../services/category_service.dart';
import '../utils/error_handler.dart';

class CategoryProvider extends ChangeNotifier {
  CategoryProvider(this._service);

  final CategoryService _service;
  List<CategoryModel> _categories = <CategoryModel>[];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _categories = await _service.fetchAll();
    } catch (error) {
      _error = ErrorHandler.message(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> create({
    required String name,
    String? color,
    String? icon,
  }) async {
    if (_isSaving) return false;
    _setSaving(true);
    try {
      final category = await _service.create(
        name: name,
        color: color,
        icon: icon,
      );
      _categories = <CategoryModel>[..._categories, category]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      _error = null;
      return true;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  Future<bool> update(CategoryModel category) async {
    if (_isSaving) return false;
    _setSaving(true);
    try {
      final saved = await _service.update(category);
      _categories =
          _categories.map((item) => item.id == saved.id ? saved : item).toList()
            ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
      _error = null;
      return true;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  Future<bool> delete(String id) async {
    if (_isSaving) return false;
    _setSaving(true);
    try {
      await _service.delete(id);
      _categories = _categories.where((item) => item.id != id).toList();
      _error = null;
      return true;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  void clear() {
    _categories = <CategoryModel>[];
    _error = null;
    notifyListeners();
  }

  void _setSaving(bool value) {
    _isSaving = value;
    notifyListeners();
  }
}
