import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/category_model.dart';

class CategoryService {
  CategoryService(this._client);

  final SupabaseClient _client;
  static const Uuid _uuid = Uuid();

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not authenticated');
    return id;
  }

  Future<List<CategoryModel>> fetchAll() async {
    final rows = await _client
        .from('categories')
        .select()
        .eq('user_id', _userId)
        .order('name');
    return rows.map(CategoryModel.fromJson).toList(growable: false);
  }

  Future<CategoryModel> create({
    required String name,
    String? color,
    String? icon,
  }) async {
    final row = await _client
        .from('categories')
        .insert(<String, dynamic>{
          'id': _uuid.v4(),
          'user_id': _userId,
          'name': name.trim(),
          'color': color,
          'icon': icon,
        })
        .select()
        .single();
    return CategoryModel.fromJson(row);
  }

  Future<CategoryModel> update(CategoryModel category) async {
    final row = await _client
        .from('categories')
        .update(<String, dynamic>{
          'name': category.name.trim(),
          'color': category.color,
          'icon': category.icon,
        })
        .eq('id', category.id)
        .eq('user_id', _userId)
        .select()
        .single();
    return CategoryModel.fromJson(row);
  }

  Future<void> delete(String id) async {
    await _client
        .from('categories')
        .delete()
        .eq('id', id)
        .eq('user_id', _userId);
  }
}
