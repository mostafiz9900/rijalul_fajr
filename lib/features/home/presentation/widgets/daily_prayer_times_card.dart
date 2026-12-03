import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/app_preferences_provider.dart';
import '../../../../core/services/prayer_time_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../providers/home_provider.dart';

/// Complete Daily Prayer Timetable Card inspired by the reference app:
/// - City / GPS location switcher + Hijri date
/// - Quick 3-icon alert toggles: Adhan Alert, Fajr Alarm, Receive Wake-up Calls
/// - Left column: 5 Farz Prayers (Fajr, Dhuhr, Asr, Maghrib, Isha)
/// - Right column: Forbidden Times (Sunrise, Zawal, Sunset) & Special Times (Ishraq, Tahajjud, Midnight)
class DailyPrayerTimesCard extends ConsumerWidget {
  const DailyPrayerTimesCard({
    super.key,
    required this.isAvailableForCall,
    required this.onToggleReceiveCalls,
    required this.onToggleAdhan,
    required this.onToggleAlarm,
  });

  final bool isAvailableForCall;
  final ValueChanged<bool> onToggleReceiveCalls;
  final ValueChanged<bool> onToggleAdhan;
  final ValueChanged<bool> onToggleAlarm;

  Future<void> _openCityPicker(BuildContext context, WidgetRef ref) async {
    final prefs = ref.read(appPreferencesProvider);
    final selected = await showModalBottomSheet<CityPreset?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CityPickerSheet(currentCityName: prefs.customCityName),
    );

    if (selected == null && !prefs.hasCustomCity) return;
    // Sentinel `name == '__GPS__'` resets to auto GPS
    if (selected?.name == '__GPS__') {
      await ref.read(appPreferencesProvider.notifier).setCustomCity(null);
      ref.invalidate(fajrScheduleProvider);
    } else if (selected != null) {
      await ref.read(appPreferencesProvider.notifier).setCustomCity(selected);
      ref.invalidate(fajrScheduleProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheduleAsync = ref.watch(fajrScheduleProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final now = ref.watch(liveClockProvider).asData?.value ?? DateTime.now();
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.softCardDecoration(),
      child: scheduleAsync.when(
        loading: () => const Column(
          children: [
            ShimmerBox(width: double.infinity, height: 34, borderRadius: 10),
            SizedBox(height: 14),
            ShimmerBox(width: double.infinity, height: 150, borderRadius: 12),
          ],
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (schedule) {
          final locationLabel = prefs.customCityName ??
              schedule.locationLabel ??
              'Auto GPS';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Location Picker + 3 Quick Toggles
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _openCityPicker(context, ref),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 18,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          locationLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    AppDateUtils.formatHijriDate(now),
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 3 Quick Toggles: Adhan, Alarm, Wake-up Calls
                  _QuickAlertIcon(
                    tooltip: 'Fajr Adhan Notification',
                    icon: prefs.adhanAlertEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    active: prefs.adhanAlertEnabled,
                    onTap: () => onToggleAdhan(!prefs.adhanAlertEnabled),
                  ),
                  const SizedBox(width: 6),
                  _QuickAlertIcon(
                    tooltip: 'Pre-Fajr Wake-up Alarm',
                    icon: prefs.fajrAlarmEnabled
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_off_outlined,
                    active: prefs.fajrAlarmEnabled,
                    onTap: () => onToggleAlarm(!prefs.fajrAlarmEnabled),
                  ),
                  const SizedBox(width: 6),
                  _QuickAlertIcon(
                    tooltip: 'Receive Wake-up Calls',
                    icon: isAvailableForCall
                        ? Icons.phone_in_talk_rounded
                        : Icons.phone_disabled_rounded,
                    active: isAvailableForCall,
                    onTap: () => onToggleReceiveCalls(!isAvailableForCall),
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),

              // 2-Column Timetable: 5 Farz Prayers | Forbidden & Special Times
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: 5 Daily Prayers
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Prayers',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.emeraldDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _PrayerTimeRow(
                            label: 'Fajr',
                            time: schedule.fajrStart,
                            highlight: schedule.phaseAt(now) ==
                                FajrPhase.duringFajr,
                          ),
                          _PrayerTimeRow(label: 'Dhuhr', time: schedule.dhuhr),
                          _PrayerTimeRow(label: 'Asr', time: schedule.asr),
                          _PrayerTimeRow(
                            label: 'Maghrib',
                            time: schedule.maghrib,
                          ),
                          _PrayerTimeRow(label: 'Isha', time: schedule.isha),
                        ],
                      ),
                    ),

                    VerticalDivider(
                      width: 24,
                      thickness: 1,
                      color: AppColors.borderLight.withValues(alpha: 0.9),
                    ),

                    // Right: Forbidden & Special Times
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.error,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Forbidden',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _PrayerTimeRow(
                            label: 'Sunrise',
                            time: schedule.fajrEnd,
                            timeColor: AppColors.error,
                          ),
                          _PrayerTimeRow(
                            label: 'Zawal',
                            time: schedule.zawal,
                            timeColor: AppColors.error,
                          ),
                          _PrayerTimeRow(
                            label: 'Sunset',
                            time: schedule.sunsetForbidden,
                            timeColor: AppColors.error,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.emerald,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Special Times',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.emeraldDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _PrayerTimeRow(
                            label: 'Ishraq',
                            time: schedule.ishraq,
                          ),
                          _PrayerTimeRow(
                            label: 'Tahajjud',
                            time: schedule.tahajjud,
                          ),
                          _PrayerTimeRow(
                            label: 'Midnight',
                            time: schedule.middleOfNight,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickAlertIcon extends StatelessWidget {
  const _QuickAlertIcon({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: active ? AppColors.emeraldSoft : AppColors.dawnCanvas,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? AppColors.emerald.withValues(alpha: 0.45)
                  : AppColors.borderLight,
            ),
          ),
          child: Icon(
            icon,
            size: 17,
            color: active ? AppColors.emeraldDark : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _PrayerTimeRow extends StatelessWidget {
  const _PrayerTimeRow({
    required this.label,
    required this.time,
    this.highlight = false,
    this.timeColor,
  });

  final String label;
  final DateTime time;
  final bool highlight;
  final Color? timeColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color:
                    highlight ? AppColors.emeraldDark : AppColors.textSecondary,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            AppDateUtils.formatTime12Hour(time),
            style: textTheme.bodySmall?.copyWith(
              color: timeColor ??
                  (highlight ? AppColors.emeraldDark : AppColors.midnightTeal),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({this.currentCityName});

  final String? currentCityName;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? kPopularCities
        : kPopularCities
            .where(
              (c) =>
                  c.name.toLowerCase().contains(_query) ||
                  c.country.toLowerCase().contains(_query),
            )
            .toList();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Prayer Time Location',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: widget.currentCityName == null
                      ? AppColors.emerald
                      : AppColors.borderLight,
                ),
              ),
              tileColor: widget.currentCityName == null
                  ? AppColors.emeraldSoft.withValues(alpha: 0.4)
                  : Colors.white,
              leading: const Icon(
                Icons.my_location_rounded,
                color: AppColors.emeraldDark,
              ),
              title: const Text('Use Device GPS (Automatic)'),
              subtitle: const Text('Calculates exact times for your location'),
              trailing: widget.currentCityName == null
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.emerald)
                  : null,
              onTap: () => Navigator.of(context).pop(
                const CityPreset(
                  name: '__GPS__',
                  country: '',
                  latitude: 0,
                  longitude: 0,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search city or district...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, index) {
                  final city = filtered[index];
                  final selected = city.name == widget.currentCityName;
                  return ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: selected
                            ? AppColors.emerald
                            : AppColors.borderLight,
                      ),
                    ),
                    tileColor: selected
                        ? AppColors.emeraldSoft.withValues(alpha: 0.35)
                        : Colors.white,
                    title: Text(city.name),
                    subtitle: Text(city.country),
                    trailing: selected
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppColors.emerald)
                        : const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textMuted),
                    onTap: () => Navigator.of(context).pop(city),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
