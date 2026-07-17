class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.userId,
    required this.month,
    required this.amount,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final DateTime month;
  final double amount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory BudgetModel.fromJson(Map<String, dynamic> json) => BudgetModel(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    month: DateTime.parse(json['month'] as String),
    amount: (json['amount'] as num).toDouble(),
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
  );
}
