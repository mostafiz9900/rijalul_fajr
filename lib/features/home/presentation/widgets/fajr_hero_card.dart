import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/prayer_time_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../providers/home_provider.dart';

class FajrHeroCard extends ConsumerWidget {
  const FajrHeroCard({
    super.key,
    required this.streakDays,
    this.totalPoints = 0,
    this.mosqueName,
  });

  final int streakDays;
  final int totalPoints;
  final String? mosqueName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheduleAsync = ref.watch(fajrScheduleProvider);
    final now = ref.watch(liveClockProvider).asData?.value ?? DateTime.now();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      child: scheduleAsync.when(
        loading: () => const _FajrHeroSkeleton(key: ValueKey('hero_skeleton')),
        error: (_, _) => _FajrHeroErrorCard(
          key: const ValueKey('hero_error'),
          onRetry: () => ref.invalidate(fajrScheduleProvider),
        ),
        data: (schedule) => _FajrHeroContent(
          key: const ValueKey('hero_content'),
          schedule: schedule,
          now: now,
          streakDays: streakDays,
          totalPoints: totalPoints,
          mosqueName: mosqueName,
        ),
      ),
    );
  }
}

class _FajrHeroContent extends StatelessWidget {
  const _FajrHeroContent({
    super.key,
    required this.schedule,
    required this.now,
    required this.streakDays,
    required this.totalPoints,
    this.mosqueName,
  });

  final FajrSchedule schedule;
  final DateTime now;
  final int streakDays;
  final int totalPoints;
  final String? mosqueName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final phase = schedule.phaseAt(now);
    final isDuringFajr = phase == FajrPhase.duringFajr;
    final countdown = AppDateUtils.formatCountdown(schedule.countdownAt(now));
    final countdownLabel = schedule.countdownLabelAt(now);

    final locationTag = switch (schedule.locationSource) {
      FajrLocationSource.gps => 'GPS Accurate',
      FajrLocationSource.customCity => schedule.locationLabel ?? 'Custom City',
      FajrLocationSource.mosque => mosqueName ?? 'Mosque Location',
      FajrLocationSource.defaultFallback => 'Default Location',
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDuringFajr
              ? const [
                  AppColors.midnightTeal,
                  Color(0xFF134E4A),
                  Color(0xFF0F3D3E),
                ]
              : const [
                  AppColors.midnightTeal,
                  AppColors.midnightTealLight,
                ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.midnightTeal.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle dawn ambient highlight in top-right
          Positioned(
            top: -36,
            right: -28,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isDuringFajr ? AppColors.emerald : AppColors.warmGold)
                    .withValues(alpha: 0.12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Hijri + Gregorian Dates & Warm Gold Streak Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppDateUtils.formatHijriDate(now),
                            style: textTheme.labelLarge?.copyWith(
                              color: AppColors.warmGold,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppDateUtils.formatGregorianDate(now),
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Fajr Streak & Points Badges
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warmGold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.warmGold.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Text(
                            '🔥 $streakDays ${streakDays == 1 ? 'Day' : 'Days'}',
                            style: textTheme.labelMedium?.copyWith(
                              color: const Color(0xFFFDE68A),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '★ $totalPoints pts',
                          style: textTheme.labelSmall?.copyWith(
                            color: const Color(0xFFA7F3D0),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Live Countdown Centerpiece
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDuringFajr
                              ? AppColors.emerald.withValues(alpha: 0.22)
                              : Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: isDuringFajr
                              ? Border.all(
                                  color:
                                      AppColors.emerald.withValues(alpha: 0.6),
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDuringFajr
                                    ? AppColors.emerald
                                    : AppColors.warmGold,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              countdownLabel,
                              style: textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        countdown,
                        style: textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Fajr Start & Fajr End (Sunrise) Pills
                Row(
                  children: [
                    Expanded(
                      child: _TimePill(
                        icon: Icons.nights_stay_rounded,
                        iconColor: AppColors.emerald,
                        label: 'Fajr Starts',
                        time: AppDateUtils.formatTime12Hour(schedule.fajrStart),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimePill(
                        icon: Icons.wb_twilight_rounded,
                        iconColor: AppColors.warmGold,
                        label: 'Fajr Ends (Sunrise)',
                        time: AppDateUtils.formatTime12Hour(schedule.fajrEnd),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Subtle Location Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      schedule.locationSource == FajrLocationSource.gps
                          ? Icons.my_location_rounded
                          : Icons.mosque_outlined,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      locationTag,
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.65),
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

class _TimePill extends StatelessWidget {
  const _TimePill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.time,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.68),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FajrHeroSkeleton extends StatelessWidget {
  const _FajrHeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const base = Color(0xFF173A42);
    const highlight = Color(0xFF23525C);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.dawnHeaderGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(
                    width: 150,
                    height: 16,
                    baseColor: base,
                    highlightColor: highlight,
                  ),
                  SizedBox(height: 6),
                  ShimmerBox(
                    width: 110,
                    height: 12,
                    baseColor: base,
                    highlightColor: highlight,
                  ),
                ],
              ),
              ShimmerBox(
                width: 88,
                height: 30,
                borderRadius: 20,
                baseColor: base,
                highlightColor: highlight,
              ),
            ],
          ),
          SizedBox(height: 26),
          Center(
            child: ShimmerBox(
              width: 120,
              height: 22,
              borderRadius: 16,
              baseColor: base,
              highlightColor: highlight,
            ),
          ),
          SizedBox(height: 12),
          Center(
            child: ShimmerBox(
              width: 210,
              height: 46,
              borderRadius: 14,
              baseColor: base,
              highlightColor: highlight,
            ),
          ),
          SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ShimmerBox(
                  width: double.infinity,
                  height: 58,
                  borderRadius: 14,
                  baseColor: base,
                  highlightColor: highlight,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: ShimmerBox(
                  width: double.infinity,
                  height: 58,
                  borderRadius: 14,
                  baseColor: base,
                  highlightColor: highlight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FajrHeroErrorCard extends StatelessWidget {
  const _FajrHeroErrorCard({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppTheme.dawnHeaderGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Icon(Icons.location_off_rounded, color: AppColors.warmGold, size: 32),
          const SizedBox(height: 10),
          Text(
            'Could not calculate Fajr times',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
