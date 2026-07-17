import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/report_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/expense_card.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/summary_card.dart';
import '../budget/budget_screen.dart';
import '../categories/category_list_screen.dart';
import '../expenses/expense_detail_screen.dart';
import '../expenses/expense_form_screen.dart';
import '../expenses/expense_list_screen.dart';
import '../reports/report_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        final now = DateTime.now();
        context.read<ExpenseProvider>().load(
          month: now,
          categoryId: null,
          updateFilter: true,
        );
        context.read<BudgetProvider>().load(now);
      case 1:
        context.read<ExpenseProvider>().load();
      case 2:
        context.read<CategoryProvider>().load();
      case 3:
        final budget = context.read<BudgetProvider>();
        budget.load(budget.selectedMonth);
      case 4:
        final report = context.read<ReportProvider>();
        report.load(report.selectedMonth);
    }
  }

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Expenses',
    ),
    NavigationDestination(
      icon: Icon(Icons.category_outlined),
      selectedIcon: Icon(Icons.category),
      label: 'Categories',
    ),
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet),
      label: 'Budget',
    ),
    NavigationDestination(
      icon: Icon(Icons.pie_chart_outline),
      selectedIcon: Icon(Icons.pie_chart),
      label: 'Reports',
    ),
  ];

  static const _titles = <String>[
    'Overview',
    'Expenses',
    'Categories',
    'Monthly Budget',
    'Reports',
  ];

  Future<void> _signOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to access your expenses.',
      confirmLabel: 'Sign Out',
    );
    if (!confirmed || !mounted) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signOut();
    if (!mounted) return;
    if (success) {
      context.read<CategoryProvider>().clear();
      context.read<ExpenseProvider>().clear();
      context.read<BudgetProvider>().clear();
      context.read<ReportProvider>().clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Unable to sign out.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(onNavigate: _selectTab),
      const ExpenseListScreen(),
      const CategoryListScreen(),
      const BudgetScreen(),
      const ReportScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: <Widget>[
          IconButton(
            tooltip: 'Sign Out',
            onPressed: context.watch<AuthProvider>().isLoading
                ? null
                : _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final content = IndexedStack(index: _selectedIndex, children: pages);
          if (constraints.maxWidth >= 900) {
            return Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: _selectTab,
                  destinations: _destinations
                      .map(
                        (item) => NavigationRailDestination(
                          icon: item.icon,
                          selectedIcon: item.selectedIcon,
                          label: Text(item.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            );
          }
          return content;
        },
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 900
          ? NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: _destinations,
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
            )
          : null,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.onNavigate, super.key});

  final ValueChanged<int> onNavigate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final now = DateTime.now();
    await Future.wait(<Future<void>>[
      context.read<CategoryProvider>().load(),
      context.read<ExpenseProvider>().load(month: now, updateFilter: true),
      context.read<BudgetProvider>().load(now),
    ]);
  }

  Future<void> _openExpenseDetail(int index) async {
    final expenses = context.read<ExpenseProvider>().expenses;
    if (index >= expenses.length) return;
    final expense = expenses[index];
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ExpenseDetailScreen(expense: expense),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openExpenseForm(int index) async {
    final expenses = context.read<ExpenseProvider>().expenses;
    if (index >= expenses.length) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ExpenseFormScreen(expense: expenses[index]),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _deleteExpense(int index) async {
    final expenses = context.read<ExpenseProvider>().expenses;
    if (index >= expenses.length) return;
    final expense = expenses[index];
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
    if (success) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseProvider>();
    final budget = context.watch<BudgetProvider>();
    final email = context.watch<AuthProvider>().user?.email ?? 'there';
    final loading = expenses.isLoading || budget.isLoading;

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: _load,
        child: loading && expenses.expenses.isEmpty
            ? const CustomScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[SliverFillRemaining(child: LoadingWidget())],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Text(
                    'Hello, $email',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text("Here's your current month at a glance."),
                  const SizedBox(height: 20),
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
                              label: 'Spent this month',
                              value: CurrencyFormatter.format(
                                budget.totalSpending,
                              ),
                              icon: Icons.payments_outlined,
                              color: Colors.deepOrange,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: SummaryCard(
                              label: 'Monthly budget',
                              value: budget.budget == null
                                  ? 'Not set'
                                  : CurrencyFormatter.format(
                                      budget.budget!.amount,
                                    ),
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: SummaryCard(
                              label: 'Remaining',
                              value: budget.remaining == null
                                  ? 'Not set'
                                  : CurrencyFormatter.format(budget.remaining!),
                              icon: Icons.savings_outlined,
                              color: budget.isOverBudget
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  if (budget.isOverBudget) ...<Widget>[
                    const SizedBox(height: 12),
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: const ListTile(
                        leading: Icon(Icons.warning_amber_rounded),
                        title: Text("You have exceeded this month's budget."),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Quick access',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _QuickButton(
                        icon: Icons.receipt_long_outlined,
                        label: 'Expenses',
                        onTap: () => widget.onNavigate(1),
                      ),
                      _QuickButton(
                        icon: Icons.category_outlined,
                        label: 'Categories',
                        onTap: () => widget.onNavigate(2),
                      ),
                      _QuickButton(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Budget',
                        onTap: () => widget.onNavigate(3),
                      ),
                      _QuickButton(
                        icon: Icons.pie_chart_outline,
                        label: 'Reports',
                        onTap: () => widget.onNavigate(4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Recent expenses',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigate(1),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (expenses.error != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(expenses.error!),
                        trailing: IconButton(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                        ),
                      ),
                    )
                  else if (expenses.expenses.isEmpty)
                    SizedBox(
                      height: 220,
                      child: EmptyStateWidget(
                        icon: Icons.receipt_long_outlined,
                        title: 'No expenses yet',
                        message:
                            'Add your first expense to see the monthly overview.',
                        actionLabel: 'Open Expenses',
                        onAction: () => widget.onNavigate(1),
                      ),
                    )
                  else
                    ...List<Widget>.generate(expenses.expenses.take(5).length, (
                      index,
                    ) {
                      final expense = expenses.expenses[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ExpenseCard(
                          expense: expense,
                          signedUrl: expenses.signedUrlFor(expense.id),
                          onTap: () => _openExpenseDetail(index),
                          onEdit: () => _openExpenseForm(index),
                          onDelete: () => _deleteExpense(index),
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 20),
    label: Text(label),
    onPressed: onTap,
  );
}
