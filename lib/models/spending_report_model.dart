import 'package:flutter/material.dart';

class CategorySpending {
  const CategorySpending({
    required this.categoryId,
    required this.name,
    required this.amount,
    required this.color,
  });

  final String? categoryId;
  final String name;
  final double amount;
  final Color color;

  double percentageOf(double total) => total <= 0 ? 0 : amount / total;
}

class SpendingReportModel {
  const SpendingReportModel({
    required this.month,
    required this.totalSpending,
    required this.budget,
    required this.byCategory,
  });

  final DateTime month;
  final double totalSpending;
  final double? budget;
  final List<CategorySpending> byCategory;

  double? get remaining => budget == null ? null : budget! - totalSpending;
}
