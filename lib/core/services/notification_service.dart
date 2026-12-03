import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'prayer_time_service.dart';

/// Schedules local Fajr Adhan & Pre-Fajr Wake-up Alarm notifications directly
/// on the user's device using `flutter_local_notifications`.
class NotificationService {
  static const int _adhanNotificationId = 1001;
  static const int _alarmNotificationId = 1002;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (e) {
      debugPrint('[NotificationService] init skipped: $e');
    }
  }

  /// Syncs scheduled Fajr Adhan and Pre-Fajr Wake-up Alarm (15 min before Fajr)
  /// with the user's preferences and latest calculated [FajrSchedule].
  Future<void> syncFajrAlerts({
    required FajrSchedule schedule,
    required bool adhanEnabled,
    required bool alarmEnabled,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await init();
    }
    if (!_initialized) return;

    final now = DateTime.now();
    final targetFajr =
        schedule.fajrStart.isAfter(now) ? schedule.fajrStart : schedule.nextFajrStart;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'rijalul_fajr_alerts',
        'Fajr Adhan & Wake-up Alarms',
        channelDescription: 'Daily Fajr Adhan and pre-Fajr wake-up reminders',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      if (adhanEnabled) {
        final scheduledUtc = tz.TZDateTime.from(targetFajr.toUtc(), tz.UTC);
        await _plugin.zonedSchedule(
          id: _adhanNotificationId,
          title: 'Fajr Time Has Begun 🕌',
          body: 'Hayya \'alas-Salah! Head to your mosque and check in to keep your Fajr streak alive.',
          scheduledDate: scheduledUtc,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } else {
        await _plugin.cancel(id: _adhanNotificationId);
      }

      if (alarmEnabled) {
        final preFajr = targetFajr.subtract(const Duration(minutes: 15));
        final alarmTime = preFajr.isAfter(now)
            ? preFajr
            : schedule.nextFajrStart.subtract(const Duration(minutes: 15));
        final scheduledUtc = tz.TZDateTime.from(alarmTime.toUtc(), tz.UTC);
        await _plugin.zonedSchedule(
          id: _alarmNotificationId,
          title: 'Time to Wake Up for Fajr ☀️',
          body: '15 minutes until Fajr. Tap "I\'m Awake!" and help wake up brothers in your circle.',
          scheduledDate: scheduledUtc,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } else {
        await _plugin.cancel(id: _alarmNotificationId);
      }
    } catch (e) {
      debugPrint('[NotificationService] schedule error: $e');
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
