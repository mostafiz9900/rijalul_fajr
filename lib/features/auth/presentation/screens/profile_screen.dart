import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/app_preferences_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../models/mosque_model.dart';
import '../../../../models/profile_model.dart';
import '../../../attendance/providers/attendance_provider.dart';
import '../../../home/providers/home_provider.dart';
import '../../../mosque/presentation/widgets/create_mosque_sheet.dart';
import '../../../mosque/providers/mosque_provider.dart';
import '../../providers/auth_provider.dart';
import 'permissions_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _openEditPhoneSheet(
    BuildContext context,
    WidgetRef ref,
    String? currentPhone,
  ) async {
    final controller = TextEditingController(text: currentPhone ?? '');
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var isSaving = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(24, 16, 24, bottomInset + 24),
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
                    const SizedBox(height: 18),
                    Text(
                      'Edit Phone Number',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Update your phone number anytime for Fajr community coordination.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.phone,
                      autofocus: true,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: '+880 1XXX-XXXXXX',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              setModalState(() => isSaving = true);
                              final ok = await ref
                                  .read(authControllerProvider.notifier)
                                  .updatePhone(controller.text);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop(ok);
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Phone Number'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    controller.dispose();

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number updated!')),
      );
    }
  }

  TimeOfDay _pgTimeToTimeOfDay(String pgTime) {
    final parts = pgTime.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '4') ?? 4;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _timeOfDayToPg(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m:00';
  }

  Future<void> _openEditCallWindowSheet(
    BuildContext context,
    WidgetRef ref,
    ProfileModel profile,
  ) async {
    var start = _pgTimeToTimeOfDay(profile.callWindowStart);
    var end = _pgTimeToTimeOfDay(profile.callWindowEnd);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var saving = false;
        String? errorMsg;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
                    const SizedBox(height: 18),
                    Text(
                      'Personal Wake-up Call Window',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose when brothers should call you for Fajr (minimum 30-minute window).',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: start,
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        start = picked;
                                        errorMsg = null;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time_rounded, size: 18),
                            label: Text('Start: ${start.format(context)}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: end,
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        end = picked;
                                        errorMsg = null;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.schedule_rounded, size: 18),
                            label: Text('End: ${end.format(context)}'),
                          ),
                        ),
                      ],
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.error),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              final startMins = start.hour * 60 + start.minute;
                              final endMins = end.hour * 60 + end.minute;
                              final diff = endMins >= startMins
                                  ? endMins - startMins
                                  : (24 * 60 - startMins) + endMins;
                              if (diff < 30) {
                                setModalState(
                                  () => errorMsg =
                                      'Please leave at least a 30-minute gap between start and end times.',
                                );
                                return;
                              }

                              setModalState(() => saving = true);
                              final ok = await ref
                                  .read(authControllerProvider.notifier)
                                  .updateCallWindow(
                                    startTime: _timeOfDayToPg(start),
                                    endTime: _timeOfDayToPg(end),
                                  );
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop(ok);
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Call Window'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personal wake-up call window updated!')),
      );
    }
  }

  Future<void> _openPrayerSettingsSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _PrayerSettingsSheet(),
    );
  }

  Future<void> _openSwitchMosqueSheet(
    BuildContext context,
    WidgetRef ref,
    String? currentMosqueId,
  ) async {
    final selectedMosque = await showModalBottomSheet<MosqueModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MosqueSwitcherSheet(currentMosqueId: currentMosqueId),
    );

    if (selectedMosque == null || !context.mounted) return;

    final ok = await ref
        .read(authControllerProvider.notifier)
        .updateMosque(selectedMosque.id);

    if (!context.mounted) return;
    if (ok) {
      ref.invalidate(leaderboardProvider);
      ref.invalidate(fajrScheduleProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Switched your mosque to ${selectedMosque.name}!'),
        ),
      );
    }
  }

  Future<void> _openAddNewMosque(BuildContext context, WidgetRef ref) async {
    final createdMosque = await CreateMosqueSheet.show(context);
    if (createdMosque == null || !context.mounted) return;

    final ok = await ref
        .read(authControllerProvider.notifier)
        .updateMosque(createdMosque.id);

    if (!context.mounted) return;
    if (ok) {
      ref.invalidate(leaderboardProvider);
      ref.invalidate(fajrScheduleProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${createdMosque.name} created and set as your mosque!'),
        ),
      );
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This permanently deletes your Rijalul Fajr profile, attendance streaks, and community memberships. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(90, 40),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final ok = await ref.read(authControllerProvider.notifier).deleteMyAccount();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete account. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading profile: $e')),
        data: (ProfileModel? profile) {
          if (profile == null) return const SizedBox.shrink();

          final AsyncValue<MosqueModel?> mosqueAsync = profile.mosqueId != null
              ? ref.watch(mosqueByIdProvider(profile.mosqueId!))
              : const AsyncData<MosqueModel?>(null);
          final mosque = mosqueAsync.asData?.value;

          return CustomScrollView(
            slivers: [
              // Deep Midnight Teal Profile Header
              SliverToBoxAdapter(
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.paddingOf(context).top + 18,
                    20,
                    24,
                  ),
                  decoration: const BoxDecoration(
                    gradient: AppTheme.dawnHeaderGradient,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white.withValues(alpha: 0.14),
                            child: Text(
                              profile.name.isNotEmpty
                                  ? profile.name[0].toUpperCase()
                                  : 'R',
                              style: textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  mosque != null
                                      ? '${mosque.name} • ${mosque.area}'
                                      : 'No mosque selected',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                                if (profile.createdAt != null)
                                  Text(
                                    'Joined ${AppDateUtils.formatGregorianDate(profile.createdAt!)}',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: Colors.white.withValues(alpha: 0.6),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // 3-Column Stats Summary Card (Current Streak | Best Streak | Total Points)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.offWhite,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _TopMetric(
                                icon: Icons.local_fire_department_rounded,
                                iconColor: AppColors.warmGold,
                                value: '${profile.currentStreak}d',
                                label: 'Current Streak',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: AppColors.borderLight,
                            ),
                            Expanded(
                              child: _TopMetric(
                                icon: Icons.workspace_premium_rounded,
                                iconColor: AppColors.warmGold,
                                value: '${profile.bestStreak}d',
                                label: 'Best Streak',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: AppColors.borderLight,
                            ),
                            Expanded(
                              child: _TopMetric(
                                icon: Icons.stars_rounded,
                                iconColor: AppColors.emerald,
                                value: '${profile.totalPoints}',
                                label: 'Total Points',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Activity Grid (Total Fajr Days & Brothers Helped)
                    Row(
                      children: [
                        Expanded(
                          child: _ActivityBox(
                            icon: Icons.wb_sunny_outlined,
                            iconColor: AppColors.warmGold,
                            value: '${profile.totalFajrDays} Days',
                            label: 'Total Fajr Check-ins',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActivityBox(
                            icon: Icons.favorite_border_rounded,
                            iconColor: AppColors.emerald,
                            value: '${profile.wakeupCallsCount} People',
                            label: 'Woken Up for Fajr',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Personal Call Window Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.softCardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    size: 20,
                                    color: AppColors.emeraldDark,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Personal Call Window',
                                    style: textTheme.titleMedium,
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () => _openEditCallWindowSheet(
                                  context,
                                  ref,
                                  profile,
                                ),
                                child: const Text(
                                  'Edit',
                                  style: TextStyle(
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Members can call you between these times before Fajr.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _TimeBox(
                                  label: 'Start',
                                  value: ProfileModel.formatPgTime(
                                    profile.callWindowStart,
                                  ),
                                  color: AppColors.dawnCanvas,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _TimeBox(
                                  label: 'End',
                                  value: ProfileModel.formatPgTime(
                                    profile.callWindowEnd,
                                  ),
                                  color: AppColors.emeraldSoft
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Contact Info (Editable Phone)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.softCardDecoration(),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.dawnCanvas,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.phone_outlined,
                              color: AppColors.midnightTeal,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Phone Number',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  (profile.phone != null &&
                                          profile.phone!.isNotEmpty)
                                      ? profile.phone!
                                      : 'Not added yet',
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _openEditPhoneSheet(
                              context,
                              ref,
                              profile.phone,
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.emerald,
                            ),
                            label: const Text(
                              'Edit',
                              style: TextStyle(
                                color: AppColors.emerald,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Local Mosque Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.softCardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Local Mosque',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.emeraldSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.mosque_rounded,
                                  color: AppColors.emeraldDark,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mosque?.name ?? 'Select your mosque',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      mosque != null
                                          ? '${mosque.area} • (${mosque.latitude.toStringAsFixed(4)}, ${mosque.longitude.toStringAsFixed(4)})'
                                          : 'Pin your mosque for GPS check-in',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _openSwitchMosqueSheet(
                                    context,
                                    ref,
                                    profile.mosqueId,
                                  ),
                                  icon: const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Change'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                  ),
                                  onPressed: () =>
                                      _openAddNewMosque(context, ref),
                                  icon: const Icon(
                                    Icons.add_location_alt_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Add Mosque'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Settings Group (Receive Calls, Prayer Settings, Permissions)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: AppTheme.softCardDecoration(),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            activeTrackColor: AppColors.emerald,
                            secondary: const Icon(
                              Icons.phone_in_talk_outlined,
                              color: AppColors.midnightTeal,
                            ),
                            title: const Text('Receive Wake-up Calls'),
                            subtitle: const Text(
                              'Appear in your mosque & circle wake-up lists',
                            ),
                            value: profile.isAvailableForCall,
                            onChanged: (value) => ref
                                .read(homeActionControllerProvider.notifier)
                                .toggleAvailableForCall(value),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.tune_rounded,
                              color: AppColors.midnightTeal,
                            ),
                            title: const Text('Prayer Calculation Settings'),
                            subtitle: Text(
                              '${prefs.madhab == 'hanafi' ? 'Hanafi' : 'Shafi'} • ${prefs.calculationMethod}',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _openPrayerSettingsSheet(context, ref),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.verified_user_outlined,
                              color: AppColors.midnightTeal,
                            ),
                            title: const Text('App Permissions'),
                            subtitle: const Text(
                              'Location, Microphone & Notification checks',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PermissionsScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Sign Out & Delete Account
                    OutlinedButton.icon(
                      onPressed: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.midnightTeal,
                      ),
                      label: const Text('Sign Out'),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () => _confirmDeleteAccount(context, ref),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      label: const Text(
                        'Delete Account',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TopMetric extends StatelessWidget {
  const _TopMetric({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(height: 4),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: AppColors.midnightTeal,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _ActivityBox extends StatelessWidget {
  const _ActivityBox({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.softCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(height: 10),
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.midnightTeal,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.midnightTeal,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerSettingsSheet extends ConsumerWidget {
  const _PrayerSettingsSheet();

  static const _methods = <(String, String)>[
    ('karachi', 'University of Islamic Sciences, Karachi'),
    ('muslimWorldLeague', 'Muslim World League'),
    ('ummAlQura', 'Umm al-Qura (Makkah)'),
    ('northAmerica', 'ISNA (North America)'),
    ('egyptian', 'Egyptian General Authority'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final notifier = ref.read(appPreferencesProvider.notifier);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
            const SizedBox(height: 18),
            Text(
              'Prayer Calculation Settings',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Text(
              'Asr Juristic Method (Madhab)',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Hanafi')),
                    selected: prefs.madhab == 'hanafi',
                    onSelected: (_) async {
                      await notifier.setMadhab('hanafi');
                      ref.invalidate(fajrScheduleProvider);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Shafi / Standard')),
                    selected: prefs.madhab == 'shafi',
                    onSelected: (_) async {
                      await notifier.setMadhab('shafi');
                      ref.invalidate(fajrScheduleProvider);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Calculation Convention',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            for (final (key, label) in _methods)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                trailing: prefs.calculationMethod == key
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.emerald,
                      )
                    : const Icon(
                        Icons.radio_button_unchecked_rounded,
                        color: AppColors.textMuted,
                      ),
                onTap: () async {
                  await notifier.setCalculationMethod(key);
                  ref.invalidate(fajrScheduleProvider);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _MosqueSwitcherSheet extends ConsumerStatefulWidget {
  const _MosqueSwitcherSheet({this.currentMosqueId});

  final String? currentMosqueId;

  @override
  ConsumerState<_MosqueSwitcherSheet> createState() =>
      _MosqueSwitcherSheetState();
}

class _MosqueSwitcherSheetState extends ConsumerState<_MosqueSwitcherSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final mosquesAsync = ref.watch(mosquesProvider);
    final textTheme = Theme.of(context).textTheme;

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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Select Your Mosque', style: textTheme.titleLarge),
                TextButton.icon(
                  onPressed: () async {
                    final created = await CreateMosqueSheet.show(context);
                    if (created != null && context.mounted) {
                      Navigator.of(context).pop(created);
                    }
                  },
                  icon: const Icon(
                    Icons.add_location_alt_outlined,
                    size: 18,
                    color: AppColors.emerald,
                  ),
                  label: const Text(
                    'Add New',
                    style: TextStyle(color: AppColors.emerald),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search mosque name or area...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            mosquesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Error loading mosques: $e'),
              ),
              data: (mosques) {
                final filtered = _query.isEmpty
                    ? mosques
                    : mosques
                        .where(
                          (m) =>
                              m.name.toLowerCase().contains(_query) ||
                              m.area.toLowerCase().contains(_query),
                        )
                        .toList();

                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final mosque = filtered[index];
                      final isSelected = mosque.id == widget.currentMosqueId;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.emerald
                                : AppColors.borderLight,
                          ),
                        ),
                        tileColor: isSelected
                            ? AppColors.emeraldSoft.withValues(alpha: 0.4)
                            : Colors.white,
                        leading: const Icon(
                          Icons.mosque_rounded,
                          color: AppColors.emeraldDark,
                        ),
                        title: Text(mosque.name),
                        subtitle: Text(mosque.area),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.emerald,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(mosque),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
