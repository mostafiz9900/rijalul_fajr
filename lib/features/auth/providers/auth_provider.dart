import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../core/services/zego_call_service.dart';
import '../../../models/profile_model.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});

/// Real-time stream of Supabase authentication events (login, signup, signout, token refresh).
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Currently signed-in Supabase [User], reactively updated from [authStateProvider].
final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (state) => state.session?.user,
    loading: () => ref.read(authRepositoryProvider).currentUser,
    error: (_, _) => null,
  );
});

/// Loads the signed-in user's row from `public.profiles`.
/// Returns `null` when signed out or if no profile row exists yet.
final currentProfileProvider = FutureProvider<ProfileModel?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  return ref.watch(authRepositoryProvider).fetchProfile(user.id);
});

/// High-level route destination driven by Supabase Auth + Profile completion.
enum AppRouteState {
  loading,
  unauthenticated,
  needsProfileSetup,
  authenticated,
}

final appRouteStateProvider = Provider<AppRouteState>((ref) {
  final authAsync = ref.watch(authStateProvider);

  if (authAsync.isLoading && ref.read(authRepositoryProvider).currentSession == null) {
    return AppRouteState.loading;
  }

  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return AppRouteState.unauthenticated;
  }

  final profileAsync = ref.watch(currentProfileProvider);
  if (profileAsync.isLoading) {
    return AppRouteState.loading;
  }

  final profile = profileAsync.asData?.value;
  if (profile == null || !profile.isProfileComplete) {
    return AppRouteState.needsProfileSetup;
  }

  return AppRouteState.authenticated;
});

/// Controller for auth mutations (Email/Password login & signup, Google OAuth,
/// profile onboarding save, and sign out).
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signInWithEmail(
            email: email,
            password: password,
          );
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  /// Returns `true` when signup succeeds. Note: if email confirmation is enabled
  /// in Supabase, `session` may be null until the user verifies their inbox.
  Future<AuthResponse?> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    AuthResponse? response;
    final result = await AsyncValue.guard(() async {
      response = await ref.read(authRepositoryProvider).signUpWithEmail(
            email: email,
            password: password,
          );
    });
    if (!ref.mounted) return null;
    state = result;
    return result.hasError ? null : response;
  }

  Future<bool> signInWithGoogle() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> completeProfileSetup({
    required String name,
    String? phone,
    required String mosqueId,
    String gender = 'male',
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).saveProfileSetup(
            userId: user.id,
            name: name,
            phone: phone,
            mosqueId: mosqueId,
            gender: gender,
          );
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> updateCallWindow({
    required String startTime,
    required String endTime,
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).updateCallWindow(
            userId: user.id,
            startTime: startTime,
            endTime: endTime,
          );
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> deleteMyAccount() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(zegoCallServiceProvider).uninit();
      await ref.read(authRepositoryProvider).deleteMyAccount();
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> updatePhone(String? phone) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).updatePhone(
            userId: user.id,
            phone: phone,
          );
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> updateMosque(String mosqueId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).updateMosque(
            userId: user.id,
            mosqueId: mosqueId,
          );
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(zegoCallServiceProvider).uninit();
      await ref.read(authRepositoryProvider).signOut();
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return;
    state = result;
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
