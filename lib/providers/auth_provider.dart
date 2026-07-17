import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../utils/error_handler.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;
  StreamSubscription<AuthState>? _subscription;
  Session? _session;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _error;
  bool _requiresEmailConfirmation = false;

  Session? get session => _session;
  User? get user => _session?.user;
  bool get isAuthenticated => user != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get requiresEmailConfirmation => _requiresEmailConfirmation;

  void initialize() {
    _session = _service.currentSession;
    _subscription = _service.authStateChanges.listen((state) {
      _session = state.session;
      _isInitializing = false;
      notifyListeners();
    });
    _isInitializing = false;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    if (_isLoading) return false;
    _setLoading(true);
    try {
      final response = await _service.signIn(email: email, password: password);
      _session = response.session;
      _error = null;
      return response.session != null;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp({required String email, required String password}) async {
    if (_isLoading) return false;
    _setLoading(true);
    try {
      final response = await _service.signUp(email: email, password: password);
      _session = response.session;
      _requiresEmailConfirmation = response.session == null;
      _error = null;
      return response.user != null;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signOut() async {
    if (_isLoading) return false;
    _setLoading(true);
    try {
      await _service.signOut();
      _session = null;
      _error = null;
      return true;
    } catch (error) {
      _error = ErrorHandler.message(error);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
