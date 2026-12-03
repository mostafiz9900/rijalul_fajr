import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/community_model.dart';
import '../../../models/profile_model.dart';

class CommunityRepository {
  CommunityRepository(this._client);

  final SupabaseClient _client;

  /// Fetches communities the signed-in user belongs to, along with member counts.
  Future<List<CommunityModel>> fetchMyCommunities(String userId) async {
    final memberships = await _client
        .from('community_members')
        .select('community_id')
        .eq('user_id', userId);

    final ids = memberships
        .map((row) => row['community_id'] as String)
        .toList();
    if (ids.isEmpty) return const [];

    final rows = await _client
        .from('communities')
        .select('*, community_members(count)')
        .inFilter('id', ids)
        .order('created_at', ascending: false);

    return rows.map((row) {
      final countList = row['community_members'] as List<dynamic>?;
      final count = (countList != null && countList.isNotEmpty)
          ? ((countList.first as Map<String, dynamic>)['count'] as num?)
                  ?.toInt() ??
              0
          : 0;
      return CommunityModel.fromJson(row, memberCount: count, isJoined: true);
    }).toList();
  }

  /// Fetches discoverable public communities, marking which ones the user joined.
  Future<List<CommunityModel>> fetchPublicCommunities(String userId) async {
    final myMemberships = await _client
        .from('community_members')
        .select('community_id')
        .eq('user_id', userId);
    final joinedIds = myMemberships
        .map((row) => row['community_id'] as String)
        .toSet();

    final rows = await _client
        .from('communities')
        .select('*, community_members(count)')
        .eq('is_public', true)
        .order('created_at', ascending: false);

    return rows.map((row) {
      final id = row['id'] as String;
      final countList = row['community_members'] as List<dynamic>?;
      final count = (countList != null && countList.isNotEmpty)
          ? ((countList.first as Map<String, dynamic>)['count'] as num?)
                  ?.toInt() ??
              0
          : 0;
      return CommunityModel.fromJson(
        row,
        memberCount: count,
        isJoined: joinedIds.contains(id),
      );
    }).toList();
  }

  Future<CommunityModel> createCommunity({
    required String userId,
    required String name,
    required String description,
    required bool isPublic,
  }) async {
    final row = await _client
        .from('communities')
        .insert({
          'name': name.trim(),
          'description': description.trim(),
          'is_public': isPublic,
          'created_by': userId,
        })
        .select()
        .single();

    return CommunityModel.fromJson(row, memberCount: 1, isJoined: true);
  }

  Future<void> joinPublicCommunity({
    required String communityId,
    required String userId,
  }) async {
    await _client.from('community_members').upsert(
      {
        'community_id': communityId,
        'user_id': userId,
        'role': 'member',
      },
      onConflict: 'community_id,user_id',
      ignoreDuplicates: true,
    );
  }

  Future<String> joinByInviteCode(String code) async {
    final result = await _client.rpc(
      'join_community_by_invite_code',
      params: {'p_code': code.trim().toUpperCase()},
    );
    return result as String;
  }

  Future<String> addMemberByPhone({
    required String communityId,
    required String phone,
  }) async {
    final result = await _client.rpc(
      'add_community_member_by_phone',
      params: {
        'p_community_id': communityId,
        'p_phone': phone.trim(),
      },
    );
    return (result as String?) ?? 'Member';
  }

  Future<void> leaveCommunity({
    required String communityId,
    required String userId,
  }) async {
    await _client
        .from('community_members')
        .delete()
        .eq('community_id', communityId)
        .eq('user_id', userId);
  }

  Future<void> deleteCommunity(String communityId) async {
    await _client.from('communities').delete().eq('id', communityId);
  }

  Future<List<CommunityMemberItem>> fetchCommunityMembers(
    String communityId,
  ) async {
    final rows = await _client
        .from('community_members')
        .select('role, joined_at, profiles(*)')
        .eq('community_id', communityId)
        .order('joined_at', ascending: true);

    final items = <CommunityMemberItem>[];
    for (final row in rows) {
      final profileJson = row['profiles'] as Map<String, dynamic>?;
      if (profileJson == null) continue;
      items.add(
        CommunityMemberItem(
          profile: ProfileModel.fromJson(profileJson),
          role: (row['role'] as String?) ?? 'member',
          joinedAt: DateTime.parse(row['joined_at'] as String).toLocal(),
        ),
      );
    }
    return items;
  }
}
