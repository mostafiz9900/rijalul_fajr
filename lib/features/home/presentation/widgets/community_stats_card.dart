import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../providers/home_provider.dart';

/// Today's live Mosque Pulse card showing awake brothers, total wake-up calls,
/// call success rate progress bar, and a 1-tap CTA into Wake-up Circle.
class CommunityStatsCard extends ConsumerWidget {
  const CommunityStatsCard({
    super.key,
    required this.onCallBrothersTap,
  });

  final VoidCallback onCallBrothersTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(todayCommunityStatsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.softCardDecoration(),
      child: statsAsync.when(
        loading: () => const Column(
          children: [
            ShimmerBox(width: double.infinity, height: 22),
            SizedBox(height: 12),
            ShimmerBox(width: double.infinity, height: 54),
          ],
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (stats) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.public_rounded,
                    size: 18,
                    color: AppColors.emeraldDark,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  "Today's Mosque Pulse",
                  style: textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    icon: Icons.wb_sunny_outlined,
                    iconColor: AppColors.warmGold,
                    label: 'Awake Today',
                    value: '${stats.awakeToday}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniStat(
                    icon: Icons.phone_in_talk_rounded,
                    iconColor: AppColors.emerald,
                    label: 'Total Calls',
                    value: '${stats.totalCallsToday}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Wake-up success rate',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${stats.successPercent}%',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.emeraldDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: stats.successRate.clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: AppColors.dawnCanvas,
                valueColor: const AlwaysStoppedAnimation(AppColors.emerald),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.volunteer_activism_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Wake up a sleeping brother (+10 pts)',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(104, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onCallBrothersTap,
                  icon: const Icon(Icons.call_rounded, size: 16),
                  label: const Text('Call Now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dawnCanvas,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.midnightTeal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
