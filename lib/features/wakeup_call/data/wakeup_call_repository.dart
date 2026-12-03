import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/date_utils.dart';
import '../../../models/call_log_model.dart';
import '../../../models/profile_model.dart';

class WakeupCallRepository {
  WakeupCallRepository(this._client);

  final SupabaseClient _client;

  /// Listens in real time to all profiles belonging to [mosqueId].
  Stream<List<ProfileModel>> watchMosqueMembers(String mosqueId) {
    return _client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('mosque_id', mosqueId)
        .order('name', ascending: true)
        .map((rows) => rows.map(ProfileModel.fromJson).toList());
  }

  /// Inserts a new row in `call_logs` when a brother initiates a wake-up call.
  Future<CallLogModel> createCallLog({
    required String callerId,
    required String callerName,
    required String receiverId,
  }) async {
    final today = AppDateUtils.toIsoDate(DateTime.now());

    final row = await _client
        .from('call_logs')
        .insert({
          'caller_id': callerId,
          'caller_name': callerName.trim().isEmpty ? 'Brother' : callerName.trim(),
          'receiver_id': receiverId,
          'date': today,
          'status': 'initiated',
        })
        .select()
        .single();

    return CallLogModel.fromJson(row);
  }

  /// Finalizes the call via the secure `complete_wakeup_call` RPC:
  /// - Updates `call_logs.status` to `'answered'` or `'missed'`.
  /// - If [didWakeUp] is `true`, marks receiver `is_awake_today = true`
  ///   and increments the caller's `wakeup_calls_count`.
  Future<void> completeWakeupCall({
    required String callLogId,
    required String receiverId,
    required bool didWakeUp,
  }) async {
    await _client.rpc(
      'complete_wakeup_call',
      params: {
        'p_call_log_id': callLogId,
        'p_receiver_id': receiverId,
        'p_did_wake_up': didWakeUp,
      },
    );
  }

  /// Fetches recent call history (both outgoing & incoming) for [userId].
  Future<List<CallLogModel>> fetchCallHistory(String userId) async {
    final rows = await _client
        .from('call_logs')
        .select()
        .or('caller_id.eq.$userId,receiver_id.eq.$userId')
        .order('created_at', ascending: false)
        .limit(40);

    return rows.map(CallLogModel.fromJson).toList();
  }
}
