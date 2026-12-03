import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../models/call_log_model.dart';
import '../../../models/profile_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/home_provider.dart';
import '../data/wakeup_call_repository.dart';

final wakeupCallRepositoryProvider = Provider<WakeupCallRepository>((ref) {
  return WakeupCallRepository(ref.watch(supabaseClientProvider));
});

/// Real-time Riverpod StreamProvider listening to every member of the signed-in
/// user's `mosque_id` from `public.profiles`.
final mosqueMembersStreamProvider = StreamProvider<List<ProfileModel>>((ref) {
  final mosqueId = ref.watch(
    currentProfileProvider.select((async) => async.asData?.value?.mosqueId),
  );

  if (mosqueId == null || mosqueId.isEmpty) {
    return Stream.value(const <ProfileModel>[]);
  }

  return ref.watch(wakeupCallRepositoryProvider).watchMosqueMembers(mosqueId);
});

/// Members who need a wake-up call (`!isAwakeForToday`, `isAvailableForCall`,
/// same gender for privacy, excluding self). Members not on cooldown appear first.
final needWakeupMembersProvider =
    Provider<AsyncValue<List<ProfileModel>>>((ref) {
  final myProfile = ref.watch(currentProfileProvider).asData?.value;
  final currentUserId = myProfile?.id ?? ref.watch(currentUserProvider)?.id;
  final myGender = myProfile?.gender ?? 'male';
  final membersAsync = ref.watch(mosqueMembersStreamProvider);

  return membersAsync.whenData((members) {
    final list = members
        .where(
          (m) =>
              m.id != currentUserId &&
              !m.isAwakeForToday &&
              m.isAvailableForCall &&
              m.gender == myGender,
        )
        .toList();

    // Prioritize members not on 5-min cooldown
    list.sort((a, b) {
      if (a.isOnCallCooldown == b.isOnCallCooldown) {
        return a.name.compareTo(b.name);
      }
      return a.isOnCallCooldown ? 1 : -1;
    });
    return list;
  });
});

/// Members of the mosque who are already awake today.
final alreadyAwakeMembersProvider =
    Provider<AsyncValue<List<ProfileModel>>>((ref) {
  final membersAsync = ref.watch(mosqueMembersStreamProvider);

  return membersAsync.whenData(
    (members) => members.where((m) => m.isAwakeForToday).toList(),
  );
});

/// Complete call history (made & received) for the signed-in user.
final callHistoryProvider = FutureProvider<List<CallLogModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(wakeupCallRepositoryProvider).fetchCallHistory(user.id);
});

/// Orchestrates logging outgoing wake-up calls and submitting post-call outcomes.
class WakeupCallController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Creates the initial `call_logs` record right before opening ZegoCloud audio call.
  Future<CallLogModel?> startCallLog({required ProfileModel receiver}) async {
    final caller = ref.read(currentProfileProvider).asData?.value;
    if (caller == null) return null;

    state = const AsyncLoading();
    CallLogModel? createdLog;
    final result = await AsyncValue.guard(() async {
      createdLog = await ref.read(wakeupCallRepositoryProvider).createCallLog(
            callerId: caller.id,
            callerName: caller.name,
            receiverId: receiver.id,
          );
    });

    if (!ref.mounted) return null;
    state = result;
    return result.hasError ? null : createdLog;
  }

  /// Submits the "Did they wake up?" bottom sheet result via Supabase RPC.
  Future<bool> submitCallOutcome({
    required String callLogId,
    required String receiverId,
    required bool didWakeUp,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(wakeupCallRepositoryProvider).completeWakeupCall(
            callLogId: callLogId,
            receiverId: receiverId,
            didWakeUp: didWakeUp,
          );
      ref.invalidate(currentProfileProvider);
      ref.invalidate(todaysIncomingCallsProvider);
      ref.invalidate(todayCommunityStatsProvider);
      ref.invalidate(callHistoryProvider);
    });

    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}

final wakeupCallControllerProvider =
    AsyncNotifierProvider<WakeupCallController, void>(WakeupCallController.new);
