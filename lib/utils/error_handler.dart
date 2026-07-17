import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class ErrorHandler {
  static String message(Object error) {
    if (kDebugMode) debugPrint('Expense Tracker error: $error');

    if (error is AuthException) {
      final text = error.message.toLowerCase();
      if (text.contains('invalid login') ||
          text.contains('invalid credentials')) {
        return 'Incorrect email or password.';
      }
      if (text.contains('email not confirmed')) {
        return 'Please verify your email before signing in.';
      }
      if (text.contains('already registered') ||
          text.contains('already exists')) {
        return 'An account already exists for this email.';
      }
      if (text.contains('network') || text.contains('socket')) {
        return 'Unable to connect. Check your internet connection.';
      }
      return 'Authentication failed. Please try again.';
    }

    if (error is PostgrestException) {
      if (error.code == '23505') return 'This record already exists.';
      if (error.code == '23503') {
        return 'This item is still in use and cannot be changed.';
      }
      if (error.code == '42501') {
        return 'You do not have permission to do that.';
      }
      if (error.code == 'PGRST301') {
        return 'Your session has expired. Please sign in again.';
      }
      return 'The data could not be saved. Please try again.';
    }

    if (error is StorageException) {
      final text = error.message.toLowerCase();
      if (text.contains('not found')) {
        return 'The receipt image no longer exists.';
      }
      if (text.contains('unauthorized') || text.contains('permission')) {
        return 'You do not have permission to access this receipt.';
      }
      return 'The receipt image could not be processed.';
    }

    final text = error.toString().toLowerCase();
    if (text.contains('socket') ||
        text.contains('network') ||
        text.contains('connection')) {
      return 'Unable to connect. Check your internet connection.';
    }
    if (text.contains('not authenticated')) {
      return 'Please sign in to continue.';
    }
    return 'Something went wrong. Please try again.';
  }
}
