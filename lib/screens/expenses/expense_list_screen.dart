import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense_model.dart';
import '../../providers/budget_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/expense_provider.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/expense_card.dart';
import '../../widgets/loading_widget.dart';
import 'expense_detail_screen.dart';
import 'expense_form_screen.dart';

class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final categories = context.read<CategoryProvider>();
      if (categories.categories.isEmpty) await categories.load();
      if (mounted) await context.read<ExpenseProvider>().load();
    });
  }

  Future<void> _pickMonth() async {
    final provider = context.read<ExpenseProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: provider.selectedMonth,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select any day in the month',
    );
    if (picked != null && mounted) await provider.load(month: picked);
  }

  Future<void> _openForm([ExpenseModel? expense]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ExpenseFormScreen(expense: expense),
      ),
    );
    if (!mounted || changed != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          expense == null ? 'Expense created.' : 'Expense updated.',
        ),
      ),
    );
    await context.read<BudgetProvider>().load(DateTime.now());
  }

  Future<void> _openDetail(ExpenseModel expense) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ExpenseDetailScreen(expense: expense),
      ),
    );
    if (!mounted || changed != true) return;
    await context.read<ExpenseProvider>().load();
    if (!mounted) return;
    await context.read<BudgetProvider>().load(DateTime.now());
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Expense updated.')));
    }
  }

  Future<void> _delete(ExpenseModel expense) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete expense?',
      message: 'The expense and its receipt image will be permanently deleted.',
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<ExpenseProvider>();
    final success = await provider.delete(expense);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Expense deleted.' : provider.error ?? 'Delete failed.',
        ),
      ),
    );
    if (success) await context.read<BudgetProvider>().load(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final categories = context.watch<CategoryProvider>().categories;
    final selectedCategory =
        categories.any((item) => item.id == provider.selectedCategoryId)
        ? provider.selectedCategoryId
        : null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final monthButton = OutlinedButton.icon(
                    onPressed: provider.isLoading ? null : _pickMonth,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(DateFormatter.month(provider.selectedMonth)),
                  );
                  final categoryFilter = DropdownButtonFormField<String?>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      isDense: true,
                    ),
                    items: <DropdownMenuItem<String?>>[
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All categories'),
                      ),
                      ...categories.map(
                        (category) => DropdownMenuItem<String?>(
                          value: category.id,
                          child: Text(
                            category.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: provider.isLoading
                        ? null
                        : (value) => provider.load(
                            categoryId: value,
                            updateFilter: true,
                          ),
                  );
                  if (constraints.maxWidth < 560) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        monthButton,
                        const SizedBox(height: 10),
                        categoryFilter,
                      ],
                    );
                  }
                  return Row(
                    children: <Widget>[
                      monthButton,
                      const SizedBox(width: 12),
                      Expanded(child: categoryFilter),
                    ],
                  );
                },
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: provider.load,
                child: provider.isLoading && provider.expenses.isEmpty
                    ? const CustomScrollView(
                        physics: AlwaysScrollableScrollPhysics(),
                        slivers: <Widget>[
                          SliverFillRemaining(child: LoadingWidget()),
                        ],
                      )
                    : provider.error != null && provider.expenses.isEmpty
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: <Widget>[
                          SliverFillRemaining(
                            child: EmptyStateWidget(
                              icon: Icons.cloud_off_outlined,
                              title: 'Unable to load expenses',
                              message: provider.error!,
                              actionLabel: 'Try Again',
                              onAction: provider.load,
                            ),
                          ),
                        ],
                      )
                    : provider.expenses.isEmpty
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: <Widget>[
                          SliverFillRemaining(
                            child: EmptyStateWidget(
                              icon: Icons.receipt_long_outlined,
                              title: 'No expenses found',
                              message:
                                  'There are no expenses for these filters.',
                              actionLabel: 'Add Expense',
                              onAction: _openForm,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: provider.expenses.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final expense = provider.expenses[index];
                          return ExpenseCard(
                            expense: expense,
                            signedUrl: provider.signedUrlFor(expense.id),
                            onTap: () => _openDetail(expense),
                            onEdit: () => _openForm(expense),
                            onDelete: () => _delete(expense),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: provider.isSaving ? null : _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Expense'),
      ),
    );
  }
}
