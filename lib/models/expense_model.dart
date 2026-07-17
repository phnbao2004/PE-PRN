import 'category_model.dart';

class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.amount,
    required this.expenseDate,
    this.categoryId,
    this.note,
    this.receiptImagePath,
    this.category,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String? categoryId;
  final String title;
  final double amount;
  final DateTime expenseDate;
  final String? note;
  final String? receiptImagePath;
  final CategoryModel? category;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['categories'];
    return ExpenseModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      categoryId: json['category_id'] as String?,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      expenseDate: DateTime.parse(json['expense_date'] as String),
      note: json['note'] as String?,
      receiptImagePath: json['receipt_image_path'] as String?,
      category: categoryJson is Map<String, dynamic>
          ? CategoryModel.fromJson(<String, dynamic>{
              'user_id': json['user_id'],
              ...categoryJson,
            })
          : null,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'user_id': userId,
    'category_id': categoryId,
    'title': title.trim(),
    'amount': amount,
    'expense_date': expenseDate.toIso8601String().split('T').first,
    'note': note?.trim().isEmpty ?? true ? null : note?.trim(),
    'receipt_image_path': receiptImagePath,
  };

  ExpenseModel copyWith({
    String? title,
    double? amount,
    DateTime? expenseDate,
    String? categoryId,
    bool clearCategory = false,
    String? note,
    bool clearNote = false,
    String? receiptImagePath,
    bool clearReceipt = false,
    CategoryModel? category,
  }) => ExpenseModel(
    id: id,
    userId: userId,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    expenseDate: expenseDate ?? this.expenseDate,
    note: clearNote ? null : note ?? this.note,
    receiptImagePath: clearReceipt
        ? null
        : receiptImagePath ?? this.receiptImagePath,
    category: clearCategory ? null : category ?? this.category,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}
