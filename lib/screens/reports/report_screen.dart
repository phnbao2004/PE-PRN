import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/spending_report_model.dart';
import '../../providers/report_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/summary_card.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ReportProvider>().load(DateTime.now()),
    );
  }

  Future<void> _pickMonth() async {
    final provider = context.read<ReportProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: provider.selectedMonth,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select any day in the month',
    );
    if (picked != null && mounted) await provider.load(picked);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final report = provider.report;
    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: () => provider.load(provider.selectedMonth),
        child: provider.isLoading
            ? const CustomScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[SliverFillRemaining(child: LoadingWidget())],
              )
            : provider.error != null && report == null
            ? CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[
                  SliverFillRemaining(
                    child: EmptyStateWidget(
                      icon: Icons.cloud_off_outlined,
                      title: 'Unable to build report',
                      message: provider.error!,
                      actionLabel: 'Try Again',
                      onAction: () => provider.load(provider.selectedMonth),
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _pickMonth,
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
                      ),
                    ),
                  ],
                  if (report != null) ...<Widget>[
                    const SizedBox(height: 16),
                    _ReportSummary(report: report),
                    const SizedBox(height: 24),
                    if (report.totalSpending <= 0)
                      const SizedBox(
                        height: 300,
                        child: EmptyStateWidget(
                          icon: Icons.pie_chart_outline,
                          title: 'No spending this month',
                          message:
                              'Add expenses to see your category breakdown.',
                        ),
                      )
                    else ...<Widget>[
                      Text(
                        'Spending by category',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            height: 280,
                            child: PieChart(
                              PieChartData(
                                centerSpaceRadius: 50,
                                sectionsSpace: 3,
                                sections: report.byCategory
                                    .map(
                                      (item) => PieChartSectionData(
                                        value: item.amount,
                                        color: item.color,
                                        radius: 85,
                                        title:
                                            '${(item.percentageOf(report.totalSpending) * 100).toStringAsFixed(0)}%',
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...report.byCategory.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: item.color,
                              ),
                              title: Text(item.name),
                              subtitle: Text(
                                '${(item.percentageOf(report.totalSpending) * 100).toStringAsFixed(1)}% of spending',
                              ),
                              trailing: Text(
                                CurrencyFormatter.format(item.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.report});

  final SpendingReportModel report;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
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
              label: 'Total spending',
              value: CurrencyFormatter.format(report.totalSpending),
              icon: Icons.payments_outlined,
              color: Colors.deepOrange,
            ),
          ),
          SizedBox(
            width: width,
            child: SummaryCard(
              label: 'Monthly budget',
              value: report.budget == null
                  ? 'Not set'
                  : CurrencyFormatter.format(report.budget!),
              icon: Icons.account_balance_wallet_outlined,
            ),
          ),
          SizedBox(
            width: width,
            child: SummaryCard(
              label: 'Remaining',
              value: report.remaining == null
                  ? 'Not set'
                  : CurrencyFormatter.format(report.remaining!),
              icon: Icons.savings_outlined,
              color: (report.remaining ?? 0) < 0 ? Colors.red : Colors.green,
            ),
          ),
        ],
      );
    },
  );
}
