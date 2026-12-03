import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/app_preferences_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/prayer_time_service.dart';
import '../../../../core/services/zego_call_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../models/mosque_model.dart';
import '../../../../models/profile_model.dart';
import '../../../attendance/presentation/screens/leaderboard_screen.dart';
import '../../../auth/presentation/screens/profile_screen.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../community/presentation/screens/communities_screen.dart';
import '../../../mosque/providers/mosque_provider.dart';
import '../../../wakeup_call/presentation/screens/wakeup_circle_screen.dart';
import '../../providers/home_provider.dart';
import '../widgets/community_stats_card.dart';
import '../widgets/daily_prayer_times_card.dart';
import '../widgets/fajr_action_button.dart';
import '../widgets/fajr_hero_card.dart';
import '../widgets/wakeup_summary_card.dart';

/// Main authenticated shell with a 5-tab Material 3 bottom navigation bar:
/// Home, Wake-up, Circles, Leaders, and Profile.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Initialize ZegoCloud call invitations once profile is ready
    ref.listen<AsyncValue<ProfileModel?>>(currentProfileProvider, (_, next) {
      final profile = next.asData?.value;
      if (profile != null) {
        ref.read(zegoCallServiceProvider).initForUser(
              userId: profile.id,
              userName: profile.name,
            );
      }
    });

    // Keep local Fajr Adhan & Alarm notifications synced whenever schedule changes
    ref.listen<AsyncValue<FajrSchedule>>(fajrScheduleProvider, (_, next) {
      final schedule = next.asData?.value;
      if (schedule != null) {
        final prefs = ref.read(appPreferencesProvider);
        ref.read(notificationServiceProvider).syncFajrAlerts(
              schedule: schedule,
              adhanEnabled: prefs.adhanAlertEnabled,
              alarmEnabled: prefs.fajrAlarmEnabled,
            );
      }
    });

    final initialProfile = ref.read(currentProfileProvider).asData?.value;
    if (initialProfile != null) {
      ref.read(zegoCallServiceProvider).initForUser(
            userId: initialProfile.id,
            userName: initialProfile.name,
          );
    }

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _HomeDashboardTab(
            onNavigateToWakeup: () => setState(() => _selectedIndex = 1),
          ),
          const WakeupCircleScreen(),
          const CommunitiesScreen(),
          const LeaderboardScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.offWhite,
          border: Border(
            top: BorderSide(
              color: AppColors.borderLight.withValues(alpha: 0.9),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.midnightTeal.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          backgroundColor: AppColors.offWhite,
          indicatorColor: AppColors.emeraldSoft,
          surfaceTintColor: Colors.transparent,
          height: 68,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(
                Icons.home_rounded,
                color: AppColors.midnightTeal,
              ),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.phone_in_talk_outlined),
              selectedIcon: Icon(
                Icons.phone_in_talk_rounded,
                color: AppColors.midnightTeal,
              ),
              label: 'Wake-up',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(
                Icons.groups_rounded,
                color: AppColors.midnightTeal,
              ),
              label: 'Circles',
            ),
            NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(
                Icons.emoji_events_rounded,
                color: AppColors.midnightTeal,
              ),
              label: 'Leaders',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(
                Icons.person_rounded,
                color: AppColors.midnightTeal,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeDashboardTab extends ConsumerWidget {
  const _HomeDashboardTab({required this.onNavigateToWakeup});

  final VoidCallback onNavigateToWakeup;

  Future<void> _refreshAll(WidgetRef ref) async {
    ref.invalidate(currentProfileProvider);
    ref.invalidate(fajrScheduleProvider);
    ref.invalidate(todaysIncomingCallsProvider);
    ref.invalidate(todayCommunityStatsProvider);
    ref.invalidate(hasCheckedInTodayProvider);
    await ref.read(fajrScheduleProvider.future);
  }

  Future<void> _syncAlerts(WidgetRef ref) async {
    final schedule = ref.read(fajrScheduleProvider).asData?.value;
    if (schedule == null) return;
    final prefs = ref.read(appPreferencesProvider);
    await ref.read(notificationServiceProvider).syncFajrAlerts(
          schedule: schedule,
          adhanEnabled: prefs.adhanAlertEnabled,
          alarmEnabled: prefs.fajrAlarmEnabled,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.emerald,
        onRefresh: () => _refreshAll(ref),
        child: profileAsync.when(
          loading: () => const _DashboardLoadingSkeleton(),
          error: (error, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 80),
              Center(
                child: Text(
                  'Unable to load dashboard: $error',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _refreshAll(ref),
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (profile) {
            if (profile == null) return const _DashboardLoadingSkeleton();

            final AsyncValue<MosqueModel?> mosqueAsync =
                profile.mosqueId != null
                    ? ref.watch(mosqueByIdProvider(profile.mosqueId!))
                    : const AsyncData<MosqueModel?>(null);
            final mosque = mosqueAsync.asData?.value;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                // Greeting & Mosque Chip
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assalamu Alaikum,',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineSmall?.copyWith(
                              color: AppColors.midnightTeal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (mosque != null)
                      Container(
                        constraints: const BoxConstraints(maxWidth: 168),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.offWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.mosque_rounded,
                              size: 16,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                mosque.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.midnightTeal,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // 1. Dynamic Fajr Hero Card (Countdown + Streak + Points)
                FajrHeroCard(
                  streakDays: profile.currentStreak,
                  totalPoints: profile.totalPoints,
                  mosqueName: mosque?.name,
                ),

                const SizedBox(height: 16),

                // 2. Context-Aware One-Tap Action Button (I'm Awake! / Check-in at Mosque)
                FajrActionButton(
                  isAwakeToday: profile.isAwakeForToday,
                  mosqueName: mosque?.name,
                ),

                const SizedBox(height: 16),

                // 3. Today's Mosque Pulse (Awake Today, Total Calls, Success %, Call Now CTA)
                CommunityStatsCard(
                  onCallBrothersTap: onNavigateToWakeup,
                ),

                const SizedBox(height: 16),

                // 4. Full Daily Prayer Times + Forbidden & Special Times + Quick Alert Toggles
                DailyPrayerTimesCard(
                  isAvailableForCall: profile.isAvailableForCall,
                  onToggleReceiveCalls: (val) => ref
                      .read(homeActionControllerProvider.notifier)
                      .toggleAvailableForCall(val),
                  onToggleAdhan: (val) async {
                    await ref
                        .read(appPreferencesProvider.notifier)
                        .setAdhanAlertEnabled(val);
                    await _syncAlerts(ref);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              val
                                  ? 'Fajr Adhan notification enabled.'
                                  : 'Fajr Adhan notification muted.',
                            ),
                          ),
                        );
                    }
                  },
                  onToggleAlarm: (val) async {
                    await ref
                        .read(appPreferencesProvider.notifier)
                        .setFajrAlarmEnabled(val);
                    await _syncAlerts(ref);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              val
                                  ? 'Pre-Fajr wake-up alarm (15 min before) enabled.'
                                  : 'Pre-Fajr wake-up alarm paused.',
                            ),
                          ),
                        );
                    }
                  },
                ),

                const SizedBox(height: 16),

                // 5. Today's Wake-up Summary & Receive Wake-up Calls Switch
                WakeupSummaryCard(
                  isAvailableForCall: profile.isAvailableForCall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DashboardLoadingSkeleton extends StatelessWidget {
  const _DashboardLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: const [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 110, height: 14),
                SizedBox(height: 6),
                ShimmerBox(width: 170, height: 24),
              ],
            ),
            ShimmerBox(width: 110, height: 34, borderRadius: 14),
          ],
        ),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 255, borderRadius: 22),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 92, borderRadius: 18),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 170, borderRadius: 16),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 215, borderRadius: 16),
      ],
    );
  }
}
