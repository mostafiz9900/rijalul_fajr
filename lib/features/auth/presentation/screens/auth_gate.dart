import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../providers/auth_provider.dart';
import 'auth_screen.dart';
import 'profile_setup_screen.dart';

/// Automatically routes users to [AuthScreen], [ProfileSetupScreen], or
/// [HomeScreen] based on Supabase's live auth stream and profile completion.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeState = ref.watch(appRouteStateProvider);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: switch (routeState) {
        AppRouteState.loading => const _DawnSplashLoader(
            key: ValueKey('loading'),
          ),
        AppRouteState.unauthenticated => const AuthScreen(
            key: ValueKey('auth'),
          ),
        AppRouteState.needsProfileSetup => const ProfileSetupScreen(
            key: ValueKey('profile_setup'),
          ),
        AppRouteState.authenticated => const HomeScreen(
            key: ValueKey('home'),
          ),
      },
    );
  }
}

class _DawnSplashLoader extends StatelessWidget {
  const _DawnSplashLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.dawnHeaderGradient,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.warmGold.withValues(alpha: 0.45),
                ),
              ),
              child: const Icon(
                Icons.nights_stay_rounded,
                size: 36,
                color: AppColors.warmGold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Rijalul Fajr',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                  ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.emerald,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
