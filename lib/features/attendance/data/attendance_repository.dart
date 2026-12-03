import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/date_utils.dart';
import '../../../models/profile_model.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.userId,
    required this.name,
    required this.currentStreak,
    required this.wakeupCallsCount,
    required this.points,
    required this.fajrDays,
  });

  final String userId;
  final String name;
  final int currentStreak;
  final int wakeupCallsCount;
  final int points;
  final int fajrDays;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      userId: (json['user_id'] ?? json['id']) as String,
      name: (json['name'] as String?) ?? 'Member',
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      wakeupCallsCount: (json['wakeup_calls_count'] as num?)?.toInt() ?? 0,
      points: (json['points'] ?? json['total_points'] as num?)?.toInt() ?? 0,
      fajrDays:
          (json['fajr_days'] ?? json['total_fajr_days'] as num?)?.toInt() ?? 0,
    );
  }

  factory LeaderboardEntry.fromProfile(ProfileModel p) {
    return LeaderboardEntry(
      userId: p.id,
      name: p.name.isEmpty ? 'Member' : p.name,
      currentStreak: p.currentStreak,
      wakeupCallsCount: p.wakeupCallsCount,
      points: p.totalPoints,
      fajrDays: p.totalFajrDays,
    );
  }
}

class AttendanceRepository {
  AttendanceRepository(this._client);

  final SupabaseClient _client;

  /// Records today's Fajr attendance via `record_mosque_checkin` RPC (+15 pts,
  /// streak, best_streak, total_fajr_days), with fallback to direct inserts.
  Future<bool> recordMosqueCheckIn({
    required String userId,
    required String mosqueId,
    required int currentStreak,
  }) async {
    try {
      final result = await _client.rpc(
        'record_mosque_checkin',
        params: {'p_mosque_id': mosqueId},
      );
      return result == true;
    } on PostgrestException catch (e) {
      if (e.code == '23505') return false;
      final today = AppDateUtils.toIsoDate(DateTime.now());
      try {
        await _client.from('attendances').insert({
          'user_id': userId,
          'mosque_id': mosqueId,
          'date': today,
        });
      } on PostgrestException catch (insertErr) {
        if (insertErr.code == '23505') return false;
        rethrow;
      }

      await _client.from('profiles').update({
        'is_awake_today': true,
        'current_streak': currentStreak + 1,
      }).eq('id', userId);
      return true;
    }
  }

  /// Fetches ranked leaderboard entries for [scope] (`mosque` | `global`)
  /// and [period] (`today` | `month` | `all`).
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required String scope,
    required String period,
    String? mosqueId,
  }) async {
    try {
      final rows = await _client.rpc(
        'fetch_leaderboard',
        params: {
          'p_scope': scope,
          'p_period': period,
          'p_mosque_id': mosqueId,
        },
      );
      if (rows is List) {
        return rows
            .cast<Map<String, dynamic>>()
            .map(LeaderboardEntry.fromJson)
            .toList();
      }
    } catch (_) {
      // Fallback if RPC is not yet deployed
    }

    final query = _client.from('profiles').select();
    final PostgrestList rows;
    if (scope == 'mosque' && mosqueId != null) {
      rows = await query
          .eq('mosque_id', mosqueId)
          .order('current_streak', ascending: false)
          .order('wakeup_calls_count', ascending: false)
          .order('name', ascending: true);
    } else {
      rows = await query
          .order('current_streak', ascending: false)
          .order('wakeup_calls_count', ascending: false)
          .order('name', ascending: true)
          .limit(50);
    }

    return rows
        .map(ProfileModel.fromJson)
        .map(LeaderboardEntry.fromProfile)
        .toList();
  }
}
