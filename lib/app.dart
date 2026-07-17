import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_constants.dart';
import 'providers/auth_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/category_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/report_provider.dart';
import 'screens/auth/sign_in_screen.dart';
import 'screens/home/home_screen.dart';
import 'services/auth_service.dart';
import 'services/budget_service.dart';
import 'services/category_service.dart';
import 'services/expense_service.dart';
import 'services/storage_service.dart';
import 'widgets/loading_widget.dart';

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({required this.isSupabaseConfigured, super.key});

  final bool isSupabaseConfigured;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
        cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
      ),
      home: isSupabaseConfigured
          ? const _AuthGate()
          : const _ConfigurationScreen(),
    );

    if (!isSupabaseConfigured) return app;

    final client = Supabase.instance.client;
    final expenseService = ExpenseService(client);
    final budgetService = BudgetService(client);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(AuthService(client))..initialize(),
        ),
        ChangeNotifierProvider<CategoryProvider>(
          create: (_) => CategoryProvider(CategoryService(client)),
        ),
        ChangeNotifierProvider<ExpenseProvider>(
          create: (_) =>
              ExpenseProvider(expenseService, StorageService(client)),
        ),
        ChangeNotifierProvider<BudgetProvider>(
          create: (_) => BudgetProvider(budgetService, expenseService),
        ),
        ChangeNotifierProvider<ReportProvider>(
          create: (_) => ReportProvider(expenseService, budgetService),
        ),
      ],
      child: app,
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) => Consumer<AuthProvider>(
    builder: (context, auth, _) {
      if (auth.isInitializing) {
        return const Scaffold(
          body: LoadingWidget(message: 'Checking session...'),
        );
      }
      return auth.isAuthenticated ? const MainShell() : const SignInScreen();
    },
  );
}

class _ConfigurationScreen extends StatelessWidget {
  const _ConfigurationScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.settings_suggest_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Supabase configuration required',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Restart the app with SUPABASE_URL and SUPABASE_ANON_KEY supplied through --dart-define. See README.md for the exact command.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
