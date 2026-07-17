import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/budget_model.dart';
import '../utils/date_formatter.dart';

class BudgetService {
  BudgetService(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not authenticated');
    return id;
  }

  Future<BudgetModel?> fetchForMonth(DateTime month) async {
    final row = await _client
        .from('monthly_budgets')
        .select()
        .eq('user_id', _userId)
        .eq('month', DateFormatter.database(DateFormatter.firstDay(month)))
        .maybeSingle();
    return row == null ? null : BudgetModel.fromJson(row);
  }

  Future<BudgetModel> upsert(DateTime month, double amount) async {
    final row = await _client
        .from('monthly_budgets')
        .upsert(<String, dynamic>{
          'user_id': _userId,
          'month': DateFormatter.database(DateFormatter.firstDay(month)),
          'amount': amount,
        }, onConflict: 'user_id,month')
        .select()
        .single();
    return BudgetModel.fromJson(row);
  }
}
