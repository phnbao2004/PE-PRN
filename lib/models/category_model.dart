import 'package:flutter/material.dart';

import '../config/app_constants.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    this.color,
    this.icon,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String? color;
  final String? icon;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    id: json['id'] as String,
    userId: json['user_id'] as String? ?? '',
    name: json['name'] as String,
    color: json['color'] as String?,
    icon: json['icon'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'user_id': userId,
    'name': name.trim(),
    'color': color,
    'icon': icon,
  };

  Color get displayColor {
    final hex = color?.replaceFirst('#', '');
    final parsed = hex == null ? null : int.tryParse(hex, radix: 16);
    return parsed == null
        ? AppConstants.categoryColors.first
        : Color(0xFF000000 | parsed);
  }

  IconData get displayIcon =>
      AppConstants.categoryIcons[icon] ?? Icons.category_outlined;

  CategoryModel copyWith({String? name, String? color, String? icon}) =>
      CategoryModel(
        id: id,
        userId: userId,
        name: name ?? this.name,
        color: color ?? this.color,
        icon: icon ?? this.icon,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}
