import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/app.dart';

void main() {
  testWidgets('shows configuration help without dart defines', (tester) async {
    await tester.pumpWidget(
      const ExpenseTrackerApp(isSupabaseConfigured: false),
    );

    expect(find.text('Supabase configuration required'), findsOneWidget);
  });
}
