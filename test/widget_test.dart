import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rijalul_fajr/core/config/safe_lifecycle_binding.dart';
import 'package:rijalul_fajr/core/theme/app_theme.dart';
import 'package:rijalul_fajr/features/auth/presentation/screens/auth_screen.dart';

void main() {
  testWidgets('AuthScreen renders Rijalul Fajr branding and actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AuthScreen(),
        ),
      ),
    );

    expect(find.text('Rijalul Fajr'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  test('SafeLifecycleWidgetsFlutterBinding inserts valid intermediate states', () {
    expect(
      SafeLifecycleWidgetsFlutterBinding.computeTransitions(
        AppLifecycleState.inactive,
        AppLifecycleState.paused,
      ),
      equals([AppLifecycleState.hidden, AppLifecycleState.paused]),
    );
    expect(
      SafeLifecycleWidgetsFlutterBinding.computeTransitions(
        AppLifecycleState.paused,
        AppLifecycleState.resumed,
      ),
      equals([
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]),
    );
    expect(
      SafeLifecycleWidgetsFlutterBinding.computeTransitions(
        AppLifecycleState.paused,
        AppLifecycleState.paused,
      ),
      isEmpty,
    );
  });
}
