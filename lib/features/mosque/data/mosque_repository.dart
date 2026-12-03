import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/mosque_model.dart';

class MosqueRepository {
  MosqueRepository(this._client);

  final SupabaseClient _client;

  Future<List<MosqueModel>> fetchMosques({String query = ''}) async {
    final trimmed = query.trim();

    final PostgrestList rows;
    if (trimmed.isEmpty) {
      rows = await _client
          .from('mosques')
          .select()
          .order('name', ascending: true);
    } else {
      rows = await _client
          .from('mosques')
          .select()
          .or('name.ilike.%$trimmed%,area.ilike.%$trimmed%')
          .order('name', ascending: true);
    }

    return rows.map(MosqueModel.fromJson).toList();
  }

  Future<MosqueModel?> fetchMosqueById(String mosqueId) async {
    final row = await _client
        .from('mosques')
        .select()
        .eq('id', mosqueId)
        .maybeSingle();

    if (row == null) return null;
    return MosqueModel.fromJson(row);
  }

  Future<MosqueModel> createMosque({
    required String name,
    required String area,
    required double latitude,
    required double longitude,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in before creating a mosque.');
    }

    // Ensure profile row exists so the mosques.created_by FK always succeeds.
    await _client.from('profiles').upsert(
      {'id': user.id},
      onConflict: 'id',
      ignoreDuplicates: true,
    );

    final row = await _client
        .from('mosques')
        .insert({
          'name': name.trim(),
          'area': area.trim(),
          'latitude': latitude,
          'longitude': longitude,
          'created_by': user.id,
        })
        .select()
        .single();

    return MosqueModel.fromJson(row);
  }
}
