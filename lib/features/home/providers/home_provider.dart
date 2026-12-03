import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_preferences_provider.dart';
import '../../../core/providers/supabase_provider.dart';
import '../../../core/services/prayer_time_service.dart';
import '../../../models/call_log_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../mosque/providers/mosque_provider.dart';
import '../data/home_repository.dart';

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepository(ref.watch(supabaseClientProvider));
});

final prayerTimeServiceProvider = Provider<PrayerTimeService>((ref) {
  return const PrayerTimeService();
});

/// Emits the current local [DateTime] immediately and every second thereafter.
final liveClockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<DateTime>.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  );
});

/// Calculates today's full prayer schedule (5 Farz + Forbidden + Special times)
/// honoring the user's preferences (Custom City / GPS / Mosque, Madhab, Method).
final fajrScheduleProvider = FutureProvider<FajrSchedule>((ref) async {
  final prefs = ref.watch(appPreferencesProvider);
  final mosqueId = ref.watch(
    currentProfileProvider.select((async) => async.asData?.value?.mosqueId),
  );
  double? mosqueLat;
  double? mosqueLng;
  String? mosqueName;

  if (mosqueId != null) {
    final mosque = await ref.watch(mosqueByIdProvider(mosqueId).future);
    mosqueLat = mosque?.latitude;
    mosqueLng = mosque?.longitude;
    mosqueName = mosque?.name;
  }

  return ref.read(prayerTimeServiceProvider).getTodayFajrSchedule(
        calculationMethod: prefs.calculationMethod,
        madhab: prefs.madhab,
        customCityName: prefs.customCityName,
        customCityLat: prefs.customCityLat,
        customCityLng: prefs.customCityLng,
        fallbackLatitude: mosqueLat,
        fallbackLongitude: mosqueLng,
        fallbackLabel: mosqueName,
      );
});

/// Today's live mosque community pulse (awake count, total calls, success %, quota).
final todayCommunityStatsProvider =
    FutureProvider<TodayCommunityStats>((ref) async {
  final mosqueId = ref.watch(
    currentProfileProvider.select((async) => async.asData?.value?.mosqueId),
  );
  return ref.watch(homeRepositoryProvider).fetchTodayStats(mosqueId: mosqueId);
});

/// Lists who called the signed-in user to wake up for Fajr today.
final todaysIncomingCallsProvider =
    FutureProvider<List<CallLogModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];

  return ref
      .watch(homeRepositoryProvider)
      .fetchTodaysIncomingCallLogs(userId: user.id);
});

/// Whether the signed-in user has already checked in at the mosque today.
final hasCheckedInTodayProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;

  return ref.watch(homeRepositoryProvider).hasCheckedInToday(userId: user.id);
});

/// Handles interactive Home Dashboard mutations (Awake toggle, Receive Calls
/// toggle, and Mosque Fajr Check-in).
class HomeActionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> toggleAwakeToday(bool nextValue) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(homeRepositoryProvider).setAwakeToday(
            userId: user.id,
            isAwake: nextValue,
          );
      ref.invalidate(currentProfileProvider);
      ref.invalidate(todayCommunityStatsProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> toggleAvailableForCall(bool nextValue) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(homeRepositoryProvider).setAvailableForCall(
            userId: user.id,
            isAvailable: nextValue,
          );
      ref.invalidate(currentProfileProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> checkInAtMosque() async {
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile == null || profile.mosqueId == null) return false;

    state = const AsyncLoading();
    var inserted = false;
    final result = await AsyncValue.guard(() async {
      inserted = await ref.read(homeRepositoryProvider).checkInAtMosque(
            userId: profile.id,
            mosqueId: profile.mosqueId!,
            currentStreak: profile.currentStreak,
          );
      ref.invalidate(hasCheckedInTodayProvider);
      ref.invalidate(currentProfileProvider);
      ref.invalidate(todayCommunityStatsProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError && inserted;
  }
}

final homeActionControllerProvider =
    AsyncNotifierProvider<HomeActionController, void>(HomeActionController.new);
