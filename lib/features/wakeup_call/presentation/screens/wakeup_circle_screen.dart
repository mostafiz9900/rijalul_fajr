import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../models/call_log_model.dart';
import '../../../../models/mosque_model.dart';
import '../../../../models/profile_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../home/providers/home_provider.dart';
import '../../../mosque/providers/mosque_provider.dart';
import '../../providers/wakeup_call_provider.dart';
import '../widgets/post_call_bottom_sheet.dart';
import 'active_call_screen.dart';

class WakeupCircleScreen extends ConsumerStatefulWidget {
  const WakeupCircleScreen({super.key});

  @override
  ConsumerState<WakeupCircleScreen> createState() => _WakeupCircleScreenState();
}

class _WakeupCircleScreenState extends ConsumerState<WakeupCircleScreen> {
  int _selectedTab = 0; // 0 = Need Wake-up, 1 = Already Awake, 2 = History
  String? _callingMemberId;

  Future<void> _initiateWakeupCall(
    ProfileModel receiver, {
    bool sequentialMode = false,
  }) async {
    if (_callingMemberId != null) return;
    final caller = ref.read(currentProfileProvider).asData?.value;
    if (caller == null) return;

    final stats = ref.read(todayCommunityStatsProvider).asData?.value;
    if (stats != null && stats.remainingDailyCalls <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Daily wake-up call limit (10/10) reached. JazakAllah Khair for your effort today!',
          ),
        ),
      );
      return;
    }

    setState(() => _callingMemberId = receiver.id);

    final callLog = await ref
        .read(wakeupCallControllerProvider.notifier)
        .startCallLog(receiver: receiver);

    if (!mounted) return;
    setState(() => _callingMemberId = null);

    if (callLog == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Could not start call log. Please check your connection.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final callEnded = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => ActiveCallScreen(
          callId: callLog.id,
          callerId: caller.id,
          callerName: caller.name,
          receiverName: receiver.name,
        ),
      ),
    );

    if (!mounted || callEnded != true) return;

    final didWakeUp = await PostCallOutcomeBottomSheet.show(
      context,
      callLogId: callLog.id,
      receiverId: receiver.id,
      receiverName: receiver.name,
    );

    if (!mounted || didWakeUp == null) return;

    // In sequential mode, check if another uncalled member is waiting
    final remainingList = ref.read(needWakeupMembersProvider).asData?.value ?? [];
    final nextMember = remainingList
        .where((m) => m.id != receiver.id && !m.isOnCallCooldown)
        .firstOrNull;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: Duration(seconds: sequentialMode && nextMember != null ? 6 : 4),
          content: Text(
            didWakeUp
                ? 'JazakAllah Khair! ${receiver.name} is awake (+10 pts).'
                : 'Logged as No Answer for ${receiver.name}.',
          ),
          action: sequentialMode && nextMember != null
              ? SnackBarAction(
                  label: 'Call Next',
                  textColor: AppColors.warmGold,
                  onPressed: () => _initiateWakeupCall(
                    nextMember,
                    sequentialMode: true,
                  ),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final currentUserId = profile?.id;
    final AsyncValue<MosqueModel?> mosqueAsync = profile?.mosqueId != null
        ? ref.watch(mosqueByIdProvider(profile!.mosqueId!))
        : const AsyncData<MosqueModel?>(null);
    final mosque = mosqueAsync.asData?.value;

    final needWakeupAsync = ref.watch(needWakeupMembersProvider);
    final alreadyAwakeAsync = ref.watch(alreadyAwakeMembersProvider);
    final historyAsync = ref.watch(callHistoryProvider);
    final stats = ref.watch(todayCommunityStatsProvider).asData?.value;
    final textTheme = Theme.of(context).textTheme;

    final sleepingList = needWakeupAsync.asData?.value ?? const <ProfileModel>[];
    final sleepingCount = sleepingList.length;
    final uncalledCount =
        sleepingList.where((m) => !m.isOnCallCooldown).length;
    final awakeCount = alreadyAwakeAsync.asData?.value.length ?? 0;
    final remainingQuota = stats?.remainingDailyCalls ?? 10;

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      body: Column(
        children: [
          // Deep Midnight Teal Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 14,
              20,
              18,
            ),
            decoration: const BoxDecoration(
              gradient: AppTheme.dawnHeaderGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Wake-up Circle',
                            style: textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mosque != null
                                ? '${mosque.name} • ${mosque.area}'
                                : 'Your mosque community',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.74),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.emerald.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.emerald,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'LIVE',
                            style: textTheme.labelSmall?.copyWith(
                              color: const Color(0xFFA7F3D0),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // 3-KPI Summary Bar (Sleeping | Uncalled | Calls Left)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HeaderKpi(
                          value: '$sleepingCount',
                          label: 'Still Sleeping',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                      Expanded(
                        child: _HeaderKpi(
                          value: '$uncalledCount',
                          label: 'Not Called Yet',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                      Expanded(
                        child: _HeaderKpi(
                          value: '$remainingQuota/10',
                          label: 'Calls Left',
                          accent: AppColors.warmGold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 3-Tab Switcher: Need Wake-up | Already Awake | History
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _CircleTabButton(
                          label: 'Sleeping',
                          count: sleepingCount,
                          selected: _selectedTab == 0,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _CircleTabButton(
                          label: 'Awake',
                          count: awakeCount,
                          selected: _selectedTab == 1,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _CircleTabButton(
                          label: 'History',
                          count: historyAsync.asData?.value.length,
                          selected: _selectedTab == 2,
                          onTap: () => setState(() => _selectedTab = 2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Sequential "Start Waking Up" Banner on Sleeping Tab
          if (_selectedTab == 0 && uncalledCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  final firstUncalled = sleepingList
                      .where((m) => !m.isOnCallCooldown)
                      .firstOrNull;
                  if (firstUncalled != null) {
                    _initiateWakeupCall(firstUncalled, sequentialMode: true);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.emeraldDark, AppColors.emerald],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emerald.withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.campaign_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Start Fajr Wake-up',
                              style: textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Call sleeping members one by one & record outcomes',
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Tab Body
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: switch (_selectedTab) {
                0 => _buildMemberList(
                    key: const ValueKey('tab_sleeping'),
                    asyncMembers: needWakeupAsync,
                    isSleepingTab: true,
                    currentUserId: currentUserId,
                  ),
                1 => _buildMemberList(
                    key: const ValueKey('tab_awake'),
                    asyncMembers: alreadyAwakeAsync,
                    isSleepingTab: false,
                    currentUserId: currentUserId,
                  ),
                _ => _buildHistoryList(
                    key: const ValueKey('tab_history'),
                    historyAsync: historyAsync,
                    currentUserId: currentUserId,
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberList({
    required Key key,
    required AsyncValue<List<ProfileModel>> asyncMembers,
    required bool isSleepingTab,
    required String? currentUserId,
  }) {
    return asyncMembers.when(
      loading: () => ListView.separated(
        key: key,
        padding: const EdgeInsets.all(20),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const ShimmerBox(
          width: double.infinity,
          height: 82,
          borderRadius: 16,
        ),
      ),
      error: (error, _) => Center(
        key: key,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 36,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'Could not connect to live mosque members.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.invalidate(mosqueMembersStreamProvider),
                child: const Text('Reconnect'),
              ),
            ],
          ),
        ),
      ),
      data: (members) {
        if (members.isEmpty) {
          return _EmptyCircleState(
            key: key,
            isSleepingTab: isSleepingTab,
          );
        }

        return ListView.separated(
          key: key,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          itemCount: members.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final member = members[index];
            if (isSleepingTab) {
              return _SleepingMemberCard(
                member: member,
                isCalling: _callingMemberId == member.id,
                onCallTap: () => _initiateWakeupCall(member),
              );
            }
            return _AwakeMemberCard(
              member: member,
              isCurrentUser: member.id == currentUserId,
            );
          },
        );
      },
    );
  }

  Widget _buildHistoryList({
    required Key key,
    required AsyncValue<List<CallLogModel>> historyAsync,
    required String? currentUserId,
  }) {
    return RefreshIndicator(
      color: AppColors.emerald,
      onRefresh: () async {
        ref.invalidate(callHistoryProvider);
        await ref.read(callHistoryProvider.future);
      },
      child: historyAsync.when(
        loading: () => ListView.separated(
          key: key,
          padding: const EdgeInsets.all(20),
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, _) => const ShimmerBox(
            width: double.infinity,
            height: 70,
            borderRadius: 14,
          ),
        ),
        error: (_, _) => Center(
          key: key,
          child: TextButton(
            onPressed: () => ref.invalidate(callHistoryProvider),
            child: const Text('Retry loading call history'),
          ),
        ),
        data: (logs) {
          if (logs.isEmpty) {
            return ListView(
              key: key,
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: AppTheme.softCardDecoration(),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 38,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No call history yet',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your outgoing and incoming Fajr wake-up calls will appear here.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            key: key,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            itemCount: logs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final log = logs[index];
              final isOutgoing = log.callerId == currentUserId;
              final isAnswered =
                  log.status == 'answered' || log.status == 'completed';
              final textTheme = Theme.of(context).textTheme;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.softCardDecoration(),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isAnswered
                            ? AppColors.emeraldSoft
                            : AppColors.warmGoldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isOutgoing
                            ? Icons.call_made_rounded
                            : Icons.call_received_rounded,
                        color: isAnswered
                            ? AppColors.emeraldDark
                            : AppColors.warmGold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isOutgoing
                                ? 'Outgoing wake-up call'
                                : 'Called by ${log.callerName}',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${AppDateUtils.formatGregorianDate(log.createdAt)} • ${AppDateUtils.formatTime12Hour(log.createdAt)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isAnswered
                            ? AppColors.emeraldSoft
                            : AppColors.dawnCanvas,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isAnswered ? 'Awake' : log.status,
                        style: textTheme.labelSmall?.copyWith(
                          color: isAnswered
                              ? AppColors.emeraldDark
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _HeaderKpi extends StatelessWidget {
  const _HeaderKpi({
    required this.value,
    required this.label,
    this.accent = Colors.white,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _CircleTabButton extends StatelessWidget {
  const _CircleTabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.offWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.midnightTeal : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.emeraldSoft
                      : Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: textTheme.labelSmall?.copyWith(
                    color: selected ? AppColors.midnightTeal : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SleepingMemberCard extends StatelessWidget {
  const _SleepingMemberCard({
    required this.member,
    required this.isCalling,
    required this.onCallTap,
  });

  final ProfileModel member;
  final bool isCalling;
  final VoidCallback onCallTap;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'B';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onCooldown = member.isOnCallCooldown;
    final windowText =
        '${ProfileModel.formatPgTime(member.callWindowStart)} – ${ProfileModel.formatPgTime(member.callWindowEnd)}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.softCardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.midnightTeal,
            child: Text(
              _initials(member.name),
              style: textTheme.titleSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name.isEmpty ? 'Mosque Member' : member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warmGoldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🔥 ${member.currentStreak}d',
                        style: textTheme.labelSmall?.copyWith(
                          color: const Color(0xFF92400E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        onCooldown ? 'Called recently' : windowText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: onCooldown
                              ? AppColors.warmGold
                              : AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor:
                  onCooldown ? AppColors.textMuted : AppColors.emerald,
              foregroundColor: Colors.white,
              minimumSize: const Size(84, 42),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: isCalling ? null : onCallTap,
            icon: isCalling
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.call_rounded, size: 17),
            label: const Text('Call'),
          ),
        ],
      ),
    );
  }
}

class _AwakeMemberCard extends StatelessWidget {
  const _AwakeMemberCard({
    required this.member,
    required this.isCurrentUser,
  });

  final ProfileModel member;
  final bool isCurrentUser;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'B';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.softCardDecoration(
        borderColor: AppColors.emerald.withValues(alpha: 0.35),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.emeraldSoft,
                child: Text(
                  _initials(member.name),
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.midnightTeal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: AppColors.offWhite,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.emerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.name.isEmpty ? 'Mosque Member' : member.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dawnCanvas,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'You',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.midnightTeal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warmGoldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🔥 ${member.currentStreak}d',
                        style: textTheme.labelSmall?.copyWith(
                          color: const Color(0xFF92400E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (member.wakeupCallsCount > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '📞 ${member.wakeupCallsCount} helped',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Awake ☀️',
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.emeraldDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCircleState extends StatelessWidget {
  const _EmptyCircleState({
    super.key,
    required this.isSleepingTab,
  });

  final bool isSleepingTab;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.softCardDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: isSleepingTab
                      ? AppColors.emeraldSoft
                      : AppColors.warmGoldSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  isSleepingTab
                      ? Icons.celebration_rounded
                      : Icons.wb_twilight_rounded,
                  size: 30,
                  color: isSleepingTab
                      ? AppColors.emeraldDark
                      : AppColors.warmGold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isSleepingTab
                    ? 'Everyone available is awake!'
                    : 'Be the first one awake today',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                isSleepingTab
                    ? 'MashaAllah! No members in your mosque are currently waiting for a wake-up call.'
                    : 'Tap "I\'m Awake! ☀️" on the Home tab to inspire your mosque community.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
