import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../models/call_log_model.dart';
import '../../providers/home_provider.dart';

/// Clean horizontal summary card showing:
/// 1. Who called the user to wake up today (`call_logs`).
/// 2. A quick toggle switch for "Receive Wake-up Calls" (`is_available_for_call`).
class WakeupSummaryCard extends ConsumerStatefulWidget {
  const WakeupSummaryCard({
    super.key,
    required this.isAvailableForCall,
  });

  final bool isAvailableForCall;

  @override
  ConsumerState<WakeupSummaryCard> createState() => _WakeupSummaryCardState();
}

class _WakeupSummaryCardState extends ConsumerState<WakeupSummaryCard> {
  bool? _optimisticAvailable;

  @override
  void didUpdateWidget(covariant WakeupSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAvailableForCall != widget.isAvailableForCall) {
      _optimisticAvailable = null;
    }
  }

  Future<void> _onToggleReceiveCalls(bool value) async {
    setState(() => _optimisticAvailable = value);

    final ok = await ref
        .read(homeActionControllerProvider.notifier)
        .toggleAvailableForCall(value);

    if (!mounted) return;
    if (!ok) {
      setState(() => _optimisticAvailable = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update call availability.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final callsAsync = ref.watch(todaysIncomingCallsProvider);
    final isAvailable = _optimisticAvailable ?? widget.isAvailableForCall;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.softCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.phone_callback_rounded,
                  size: 18,
                  color: AppColors.emeraldDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Wake-up Summary",
                      style: textTheme.titleMedium,
                    ),
                    Text(
                      'Who called you to wake up today',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              callsAsync.maybeWhen(
                data: (calls) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dawnCanvas,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${calls.length}',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.midnightTeal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Horizontal Callers Strip
          SizedBox(
            height: 76,
            child: callsAsync.when(
              loading: () => ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, _) => const ShimmerBox(
                  width: 164,
                  height: 76,
                  borderRadius: 14,
                ),
              ),
              error: (_, _) => Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.dawnCanvas,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Could not load today\'s call logs.',
                      style: textTheme.bodySmall,
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(todaysIncomingCallsProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (calls) {
                if (calls.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.dawnCanvas,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.bedtime_outlined,
                          color: AppColors.textMuted,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No wake-up calls logged yet today. Turn on "Receive Wake-up Calls" below so brothers can ring you.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: calls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, index) => _CallerChipCard(log: calls[index]),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Quick Toggle Switch: Receive Wake-up Calls (is_available_for_call)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isAvailable
                  ? AppColors.emeraldSoft.withValues(alpha: 0.45)
                  : AppColors.dawnCanvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isAvailable
                    ? AppColors.emerald.withValues(alpha: 0.45)
                    : AppColors.borderLight,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isAvailable
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  size: 22,
                  color: isAvailable
                      ? AppColors.emeraldDark
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Receive Wake-up Calls',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        isAvailable
                            ? 'Brothers in your mosque can call you before Fajr'
                            : 'Paused — you will not appear in the wake-up list',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: isAvailable,
                  activeTrackColor: AppColors.emerald,
                  onChanged: _onToggleReceiveCalls,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CallerChipCard extends StatelessWidget {
  const _CallerChipCard({required this.log});

  final CallLogModel log;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'B';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isAnswered = log.status == 'answered' || log.status == 'completed';

    return Container(
      width: 184,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.midnightTeal,
            child: Text(
              _initials(log.callerName),
              style: textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.callerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      isAnswered
                          ? Icons.call_received_rounded
                          : Icons.call_missed_rounded,
                      size: 13,
                      color:
                          isAnswered ? AppColors.emerald : AppColors.warmGold,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        AppDateUtils.formatTime12Hour(log.createdAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
