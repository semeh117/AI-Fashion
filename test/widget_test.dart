import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project/app.dart';
import 'package:project/core/providers/core_providers.dart';

void main() {
  testWidgets('renders auth page when session is empty', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const FashionAdvisorApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Fashion Advisor'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}

