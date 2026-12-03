import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../../models/profile_model.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;

  User? get currentUser => _client.auth.currentUser;

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  Future<bool> signInWithGoogle() {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : Env.oauthRedirectUrl,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: kIsWeb ? null : Env.oauthRedirectUrl,
    );
  }

  Future<void> signOut() {
    return _client.auth.signOut();
  }

  Future<void> deleteMyAccount() async {
    await _client.rpc('delete_my_account');
    await _client.auth.signOut();
  }

  Future<ProfileModel?> fetchProfile(String userId) async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return ProfileModel.fromJson(data);
  }

  Future<ProfileModel> saveProfileSetup({
    required String userId,
    required String name,
    String? phone,
    required String mosqueId,
    String gender = 'male',
  }) async {
    final cleanedPhone = phone?.trim();

    final data = await _client
        .from('profiles')
        .upsert(
          {
            'id': userId,
            'name': name.trim(),
            'phone': (cleanedPhone == null || cleanedPhone.isEmpty)
                ? null
                : cleanedPhone,
            'mosque_id': mosqueId,
            'gender': gender,
          },
          onConflict: 'id',
        )
        .select()
        .single();

    return ProfileModel.fromJson(data);
  }

  Future<void> updateCallWindow({
    required String userId,
    required String startTime,
    required String endTime,
  }) async {
    await _client
        .from('profiles')
        .update({
          'call_window_start': startTime,
          'call_window_end': endTime,
        })
        .eq('id', userId);
  }

  Future<void> updatePhone({
    required String userId,
    required String? phone,
  }) async {
    final cleaned = phone?.trim();
    await _client
        .from('profiles')
        .update({'phone': (cleaned == null || cleaned.isEmpty) ? null : cleaned})
        .eq('id', userId);
  }

  Future<void> updateMosque({
    required String userId,
    required String mosqueId,
  }) async {
    await _client
        .from('profiles')
        .update({'mosque_id': mosqueId})
        .eq('id', userId);
  }
}
