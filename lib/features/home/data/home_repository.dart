import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/date_utils.dart';
import '../../../models/call_log_model.dart';

class TodayCommunityStats {
  const TodayCommunityStats({
    this.awakeToday = 0,
    this.totalCallsToday = 0,
    this.answeredCallsToday = 0,
    this.myCallsToday = 0,
  });

  final int awakeToday;
  final int totalCallsToday;
  final int answeredCallsToday;
  final int myCallsToday;

  double get successRate =>
      totalCallsToday == 0 ? 0 : (answeredCallsToday / totalCallsToday);

  int get successPercent => (successRate * 100).round();

  static const int dailyCallQuota = 10;
  int get remainingDailyCalls => (dailyCallQuota - myCallsToday).clamp(0, dailyCallQuota);

  factory TodayCommunityStats.fromJson(Map<String, dynamic> json) {
    return TodayCommunityStats(
      awakeToday: (json['awake_today'] as num?)?.toInt() ?? 0,
      totalCallsToday: (json['total_calls_today'] as num?)?.toInt() ?? 0,
      answeredCallsToday: (json['answered_calls_today'] as num?)?.toInt() ?? 0,
      myCallsToday: (json['my_calls_today'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeRepository {
  HomeRepository(this._client);

  final SupabaseClient _client;

  Future<void> setAwakeToday({
    required String userId,
    required bool isAwake,
  }) async {
    try {
      await _client.rpc(
        'mark_awake_today',
        params: {'p_is_awake': isAwake},
      );
    } on PostgrestException {
      // Fallback for databases that have not yet run the upgraded RPC
      await _client
          .from('profiles')
          .update({'is_awake_today': isAwake})
          .eq('id', userId);
    }
  }

  Future<void> setAvailableForCall({
    required String userId,
    required bool isAvailable,
  }) async {
    await _client
        .from('profiles')
        .update({'is_available_for_call': isAvailable})
        .eq('id', userId);
  }

  Future<List<CallLogModel>> fetchTodaysIncomingCallLogs({
    required String userId,
  }) async {
    final today = AppDateUtils.toIsoDate(DateTime.now());
    final rows = await _client
        .from('call_logs')
        .select()
        .eq('receiver_id', userId)
        .eq('date', today)
        .order('created_at', ascending: false);

    return rows.map(CallLogModel.fromJson).toList();
  }

  Future<bool> hasCheckedInToday({required String userId}) async {
    final today = AppDateUtils.toIsoDate(DateTime.now());
    final row = await _client
        .from('attendances')
        .select('id')
        .eq('user_id', userId)
        .eq('date', today)
        .maybeSingle();

    return row != null;
  }

  Future<TodayCommunityStats> fetchTodayStats({String? mosqueId}) async {
    try {
      final result = await _client.rpc(
        'get_today_community_stats',
        params: {'p_mosque_id': mosqueId},
      );
      if (result is Map<String, dynamic>) {
        return TodayCommunityStats.fromJson(result);
      }
      return const TodayCommunityStats();
    } catch (_) {
      return const TodayCommunityStats();
    }
  }

  /// Inserts today's Fajr attendance row and updates the user's streak & awake status.
  Future<bool> checkInAtMosque({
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
      // Fallback if RPC is not yet created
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
}
