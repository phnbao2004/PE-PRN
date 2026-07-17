import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense_model.dart';
import '../../providers/expense_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import 'expense_form_screen.dart';

class ExpenseDetailScreen extends StatelessWidget {
  const ExpenseDetailScreen({required this.expense, super.key});

  final ExpenseModel expense;

  Future<void> _edit(BuildContext context) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ExpenseFormScreen(expense: expense),
      ),
    );
    if (changed == true && context.mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final signedUrl = provider.signedUrlFor(expense.id);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Details'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit',
            onPressed: provider.isSaving ? null : () => _edit(context),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (expense.receiptImagePath != null)
                    Container(
                      height: 340,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: signedUrl == null
                          ? Center(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    provider.refreshSignedUrl(expense),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Load receipt'),
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: signedUrl,
                              fit: BoxFit.contain,
                              placeholder: (_, _) => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              errorWidget: (_, _, _) => Center(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      provider.refreshSignedUrl(expense),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Refresh receipt link'),
                                ),
                              ),
                            ),
                    ),
                  if (expense.receiptImagePath != null)
                    const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            expense.title,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            CurrencyFormatter.format(expense.amount),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const Divider(height: 32),
                          _DetailRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Date',
                            value: DateFormatter.display(expense.expenseDate),
                          ),
                          const SizedBox(height: 14),
                          _DetailRow(
                            icon:
                                expense.category?.displayIcon ??
                                Icons.category_outlined,
                            label: 'Category',
                            value: expense.category?.name ?? 'Uncategorized',
                          ),
                          if (expense.note?.isNotEmpty ?? false) ...<Widget>[
                            const SizedBox(height: 14),
                            _DetailRow(
                              icon: Icons.notes_outlined,
                              label: 'Note',
                              value: expense.note!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Icon(icon, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 2),
            Text(value),
          ],
        ),
      ),
    ],
  );
}
