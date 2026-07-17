import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/expense_model.dart';
import '../utils/date_formatter.dart';

class ExpenseService {
  ExpenseService(this._client);

  final SupabaseClient _client;

  String get currentUserId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not authenticated');
    return id;
  }

  static const String _selection = '*, categories(id, name, color, icon)';

  Future<List<ExpenseModel>> fetchForMonth(
    DateTime month, {
    String? categoryId,
  }) async {
    final start = DateFormatter.firstDay(month);
    final end = DateFormatter.firstDayOfNextMonth(start);
    var query = _client
        .from('expenses')
        .select(_selection)
        .eq('user_id', currentUserId)
        .gte('expense_date', DateFormatter.database(start))
        .lt('expense_date', DateFormatter.database(end));
    if (categoryId != null) query = query.eq('category_id', categoryId);
    final rows = await query
        .order('expense_date', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(ExpenseModel.fromJson).toList(growable: false);
  }

  Future<List<ExpenseModel>> fetchRecent({int limit = 5}) async {
    final rows = await _client
        .from('expenses')
        .select(_selection)
        .eq('user_id', currentUserId)
        .order('expense_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(ExpenseModel.fromJson).toList(growable: false);
  }

  Future<ExpenseModel> findById(String id) async {
    final row = await _client
        .from('expenses')
        .select(_selection)
        .eq('id', id)
        .eq('user_id', currentUserId)
        .single();
    return ExpenseModel.fromJson(row);
  }

  Future<ExpenseModel> create(ExpenseModel expense) async {
    final row = await _client
        .from('expenses')
        .insert(expense.toJson())
        .select(_selection)
        .single();
    return ExpenseModel.fromJson(row);
  }

  Future<ExpenseModel> update(ExpenseModel expense) async {
    final values = expense.toJson()
      ..remove('id')
      ..remove('user_id');
    final row = await _client
        .from('expenses')
        .update(values)
        .eq('id', expense.id)
        .eq('user_id', currentUserId)
        .select(_selection)
        .single();
    return ExpenseModel.fromJson(row);
  }

  Future<void> delete(String id) async {
    await _client
        .from('expenses')
        .delete()
        .eq('id', id)
        .eq('user_id', currentUserId);
  }
}
