import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/budget_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/summary_card.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(DateTime.now()));
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _load(DateTime month) async {
    final provider = context.read<BudgetProvider>();
    await provider.load(month);
    if (!mounted) return;
    _amountController.text = provider.budget == null
        ? ''
        : CurrencyFormatter.input(provider.budget!.amount);
  }

  Future<void> _pickMonth() async {
    final provider = context.read<BudgetProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: provider.selectedMonth,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select any day in the month',
    );
    if (picked != null && mounted) await _load(picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final provider = context.read<BudgetProvider>();
    final amount = double.parse(
      _amountController.text.replaceAll(',', '').trim(),
    );
    final success = await provider.save(amount);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Monthly budget saved.' : provider.error ?? 'Save failed.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BudgetProvider>();
    final remaining = provider.remaining;
    final statusColor = provider.isOverBudget
        ? Colors.red
        : remaining == 0
        ? Colors.orange
        : Colors.green;

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: () => _load(provider.selectedMonth),
        child: provider.isLoading
            ? const CustomScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[SliverFillRemaining(child: LoadingWidget())],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: provider.isSaving ? null : _pickMonth,
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text(DateFormatter.month(provider.selectedMonth)),
                    ),
                  ),
                  if (provider.error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(provider.error!),
                        trailing: IconButton(
                          onPressed: () => _load(provider.selectedMonth),
                          icon: const Icon(Icons.refresh),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth >= 720
                          ? (constraints.maxWidth - 24) / 3
                          : constraints.maxWidth;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: <Widget>[
                          SizedBox(
                            width: width,
                            child: SummaryCard(
                              label: 'Monthly budget',
                              value: provider.budget == null
                                  ? 'Not set'
                                  : CurrencyFormatter.format(
                                      provider.budget!.amount,
                                    ),
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: SummaryCard(
                              label: 'Total spending',
                              value: CurrencyFormatter.format(
                                provider.totalSpending,
                              ),
                              icon: Icons.payments_outlined,
                              color: Colors.deepOrange,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: SummaryCard(
                              label: 'Remaining',
                              value: remaining == null
                                  ? 'Not set'
                                  : CurrencyFormatter.format(remaining),
                              icon: Icons.savings_outlined,
                              color: statusColor,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  if (provider.budget != null) ...<Widget>[
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                const Text('Budget used'),
                                Text(
                                  '${(provider.percentageUsed * 100).toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                              minHeight: 10,
                              borderRadius: BorderRadius.circular(20),
                              value: provider.percentageUsed.clamp(0, 1),
                              color: provider.isOverBudget ? Colors.red : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (provider.isOverBudget) ...<Widget>[
                    const SizedBox(height: 12),
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: const ListTile(
                        leading: Icon(Icons.warning_amber_rounded),
                        title: Text("You have exceeded this month's budget."),
                        subtitle: Text(
                          'Review your expenses and adjust your plan.',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              provider.budget == null
                                  ? 'Set a monthly budget'
                                  : 'Update monthly budget',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _amountController,
                              enabled: !provider.isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Budget amount',
                                prefixText: '\$ ',
                                prefixIcon: Icon(
                                  Icons.account_balance_wallet_outlined,
                                ),
                              ),
                              validator: (value) =>
                                  Validators.amount(value, allowZero: true),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: provider.isSaving ? null : _save,
                              icon: provider.isSaving
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined),
                              label: Text(
                                provider.isSaving ? 'Saving...' : 'Save Budget',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
