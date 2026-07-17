import 'package:flutter/material.dart';

abstract final class AppConstants {
  static const String appName = 'Personal Expense Tracker';
  static const String receiptBucket = 'receipts';
  static const Duration signedUrlLifetime = Duration(hours: 1);

  static const List<Color> categoryColors = <Color>[
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFDC2626),
    Color(0xFFEA580C),
    Color(0xFF16A34A),
    Color(0xFF0891B2),
    Color(0xFF475569),
  ];

  static const Map<String, IconData> categoryIcons = <String, IconData>{
    'shopping_cart': Icons.shopping_cart_outlined,
    'restaurant': Icons.restaurant_outlined,
    'home': Icons.home_outlined,
    'directions_car': Icons.directions_car_outlined,
    'health': Icons.medical_services_outlined,
    'school': Icons.school_outlined,
    'flight': Icons.flight_outlined,
    'more': Icons.category_outlined,
  };
}
