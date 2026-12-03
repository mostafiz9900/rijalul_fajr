import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/prayer_time_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/home_provider.dart';
import '../../mosque/providers/mosque_provider.dart';
import '../data/attendance_repository.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(ref.watch(supabaseClientProvider));
});

typedef LeaderboardQuery = ({String scope, String period});

/// Fetches ranked members by scope (`mosque` | `global`) and period (`today` | `month` | `all`).
final leaderboardProvider =
    FutureProvider.family<List<LeaderboardEntry>, LeaderboardQuery>(
  (ref, query) async {
    final mosqueId = ref.watch(
      currentProfileProvider.select((async) => async.asData?.value?.mosqueId),
    );
    if (query.scope == 'mosque' && (mosqueId == null || mosqueId.isEmpty)) {
      return const [];
    }

    return ref.watch(attendanceRepositoryProvider).fetchLeaderboard(
          scope: query.scope,
          period: query.period,
          mosqueId: mosqueId,
        );
  },
);

enum CheckInStatus {
  success,
  alreadyCheckedIn,
  tooFar,
  outsideFajrWindow,
  locationError,
  noMosque,
  error,
}

class CheckInResult {
  const CheckInResult({
    required this.status,
    required this.message,
    this.distanceMeters,
    this.newStreak,
    this.mosqueName,
  });

  final CheckInStatus status;
  final String message;
  final double? distanceMeters;
  final int? newStreak;
  final String? mosqueName;
}

/// Handles GPS-verified Fajr mosque check-in (<= 100 m & within Fajr window).
class AttendanceController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<CheckInResult> verifyAndCheckIn() async {
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile == null || profile.mosqueId == null) {
      return const CheckInResult(
        status: CheckInStatus.noMosque,
        message: 'Please select your local mosque in Profile before checking in.',
      );
    }

    state = const AsyncLoading();

    try {
      final schedule = await ref.read(fajrScheduleProvider.future);
      final now = DateTime.now();
      if (schedule.phaseAt(now) != FajrPhase.duringFajr) {
        if (ref.mounted) state = const AsyncData(null);
        return const CheckInResult(
          status: CheckInStatus.outsideFajrWindow,
          message:
              'Mosque check-in is only open during the Fajr prayer window (between Fajr start and Sunrise).',
        );
      }

      final mosque =
          await ref.read(mosqueByIdProvider(profile.mosqueId!).future);
      if (mosque == null) {
        if (ref.mounted) state = const AsyncData(null);
        return const CheckInResult(
          status: CheckInStatus.noMosque,
          message: 'Your selected mosque could not be found. Please reselect it.',
        );
      }

      final locationService = ref.read(locationServiceProvider);
      final position = await locationService.getCurrentPosition();
      final distanceMeters = locationService.distanceInMeters(
        startLatitude: position.latitude,
        startLongitude: position.longitude,
        endLatitude: mosque.latitude,
        endLongitude: mosque.longitude,
      );

      if (distanceMeters > LocationService.mosqueCheckInRadiusMeters) {
        if (ref.mounted) state = const AsyncData(null);
        return CheckInResult(
          status: CheckInStatus.tooFar,
          distanceMeters: distanceMeters,
          mosqueName: mosque.name,
          message:
              'You are currently ${LocationService.formatDistance(distanceMeters)} away from ${mosque.name}. Please check in once you are within 100 m.',
        );
      }

      final inserted =
          await ref.read(attendanceRepositoryProvider).recordMosqueCheckIn(
                userId: profile.id,
                mosqueId: mosque.id,
                currentStreak: profile.currentStreak,
              );

      if (!ref.mounted) {
        return CheckInResult(
          status: inserted
              ? CheckInStatus.success
              : CheckInStatus.alreadyCheckedIn,
          message: '',
        );
      }

      ref.invalidate(hasCheckedInTodayProvider);
      ref.invalidate(currentProfileProvider);
      ref.invalidate(todayCommunityStatsProvider);
      ref.invalidate(leaderboardProvider);
      state = const AsyncData(null);

      if (!inserted) {
        return CheckInResult(
          status: CheckInStatus.alreadyCheckedIn,
          mosqueName: mosque.name,
          newStreak: profile.currentStreak,
          distanceMeters: distanceMeters,
          message:
              'Your Fajr attendance at ${mosque.name} is already recorded today!',
        );
      }

      return CheckInResult(
        status: CheckInStatus.success,
        mosqueName: mosque.name,
        newStreak: profile.currentStreak + 1,
        distanceMeters: distanceMeters,
        message: 'Alhamdulillah! Fajr check-in verified at ${mosque.name}.',
      );
    } on LocationException catch (e) {
      if (ref.mounted) state = const AsyncData(null);
      return CheckInResult(
        status: CheckInStatus.locationError,
        message: e.message,
      );
    } catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
      return CheckInResult(
        status: CheckInStatus.error,
        message: 'Check-in failed: $e',
      );
    }
  }
}

final attendanceControllerProvider =
    AsyncNotifierProvider<AttendanceController, void>(AttendanceController.new);
