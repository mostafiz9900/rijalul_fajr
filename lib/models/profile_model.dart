import '../core/utils/date_utils.dart';

class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.name,
    this.phone,
    this.mosqueId,
    this.gender = 'male',
    this.isAvailableForCall = false,
    this.isAwakeToday = false,
    this.lastAwakeDate,
    this.callWindowStart = '04:30:00',
    this.callWindowEnd = '06:00:00',
    this.lastCalledAt,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.totalFajrDays = 0,
    this.totalPoints = 0,
    this.wakeupCallsCount = 0,
    this.createdAt,
  });

  final String id;
  final String name;
  final String? phone;
  final String? mosqueId;
  final String gender;
  final bool isAvailableForCall;
  final bool isAwakeToday;
  final String? lastAwakeDate;
  final String callWindowStart;
  final String callWindowEnd;
  final DateTime? lastCalledAt;
  final int currentStreak;
  final int bestStreak;
  final int totalFajrDays;
  final int totalPoints;
  final int wakeupCallsCount;
  final DateTime? createdAt;

  /// A user has completed onboarding once they have both a name and a mosque.
  bool get isProfileComplete =>
      name.trim().isNotEmpty && mosqueId != null && mosqueId!.isNotEmpty;

  /// Daily auto-reset check: even without a server cron job, yesterday's awake
  /// flag automatically expires at midnight.
  bool get isAwakeForToday {
    if (!isAwakeToday) return false;
    if (lastAwakeDate == null) return true;
    return lastAwakeDate == AppDateUtils.toIsoDate(DateTime.now());
  }

  /// True if someone already called this member within the last 5 minutes.
  bool get isOnCallCooldown {
    if (lastCalledAt == null) return false;
    return DateTime.now().difference(lastCalledAt!).inMinutes < 5;
  }

  /// Checks whether [now] falls within the user's preferred call window.
  bool isWithinCallWindow(DateTime now) {
    final startMins = _parseTimeToMinutes(callWindowStart);
    final endMins = _parseTimeToMinutes(callWindowEnd);
    final nowMins = now.hour * 60 + now.minute;
    if (startMins <= endMins) {
      return nowMins >= startMins && nowMins <= endMins;
    }
    // Overnight window (e.g., 23:30 to 05:30)
    return nowMins >= startMins || nowMins <= endMins;
  }

  /// Human-readable start/end time, e.g. "4:30 AM".
  static String formatPgTime(String pgTime) {
    final total = _parseTimeToMinutes(pgTime);
    final h24 = (total ~/ 60) % 24;
    final m = total % 60;
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  static int _parseTimeToMinutes(String pgTime) {
    final parts = pgTime.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '4') ?? 4;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30;
    return (h * 60) + m;
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      mosqueId: json['mosque_id'] as String?,
      gender: (json['gender'] as String?) ?? 'male',
      isAvailableForCall: (json['is_available_for_call'] as bool?) ?? false,
      isAwakeToday: (json['is_awake_today'] as bool?) ?? false,
      lastAwakeDate: json['last_awake_date'] as String?,
      callWindowStart: (json['call_window_start'] as String?) ?? '04:30:00',
      callWindowEnd: (json['call_window_end'] as String?) ?? '06:00:00',
      lastCalledAt: json['last_called_at'] != null
          ? DateTime.tryParse(json['last_called_at'] as String)?.toLocal()
          : null,
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['best_streak'] as num?)?.toInt() ?? 0,
      totalFajrDays: (json['total_fajr_days'] as num?)?.toInt() ?? 0,
      totalPoints: (json['total_points'] as num?)?.toInt() ?? 0,
      wakeupCallsCount: (json['wakeup_calls_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)?.toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'mosque_id': mosqueId,
      'gender': gender,
      'is_available_for_call': isAvailableForCall,
      'is_awake_today': isAwakeToday,
      'last_awake_date': lastAwakeDate,
      'call_window_start': callWindowStart,
      'call_window_end': callWindowEnd,
      'current_streak': currentStreak,
      'best_streak': bestStreak,
      'total_fajr_days': totalFajrDays,
      'total_points': totalPoints,
      'wakeup_calls_count': wakeupCallsCount,
    };
  }
}
