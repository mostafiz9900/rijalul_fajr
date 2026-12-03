import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/prayer_time_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../attendance/presentation/widgets/checkin_dialogs.dart';
import '../../../attendance/providers/attendance_provider.dart';
import '../../providers/home_provider.dart';

/// Context-aware One-Tap Action Button:
/// - Before Fajr (at home): Large glowing "I'm Awake! ☀️" toggle button.
/// - During Fajr time: Prominent "Check-in at Mosque 🕌" button.
class FajrActionButton extends ConsumerStatefulWidget {
  const FajrActionButton({
    super.key,
    required this.isAwakeToday,
    this.mosqueName,
  });

  final bool isAwakeToday;
  final String? mosqueName;

  @override
  ConsumerState<FajrActionButton> createState() => _FajrActionButtonState();
}

class _FajrActionButtonState extends ConsumerState<FajrActionButton> {
  bool? _optimisticAwake;
  bool _isBusy = false;

  @override
  void didUpdateWidget(covariant FajrActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAwakeToday != widget.isAwakeToday) {
      _optimisticAwake = null;
    }
  }

  Future<void> _handleAwakeToggle(bool currentAwake) async {
    if (_isBusy) return;
    final nextValue = !currentAwake;
    setState(() {
      _optimisticAwake = nextValue;
      _isBusy = true;
    });

    final ok = await ref
        .read(homeActionControllerProvider.notifier)
        .toggleAwakeToday(nextValue);

    if (!mounted) return;
    setState(() => _isBusy = false);

    if (!ok) {
      setState(() => _optimisticAwake = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update awake status. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nextValue
                ? 'MashaAllah! Your mosque brothers can see you are awake.'
                : 'Awake status reset for today.',
          ),
        ),
      );
  }

  Future<void> _handleMosqueCheckIn() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    final result = await ref
        .read(attendanceControllerProvider.notifier)
        .verifyAndCheckIn();

    if (!mounted) return;
    setState(() => _isBusy = false);

    switch (result.status) {
      case CheckInStatus.success:
        await CheckInSuccessDialog.show(
          context,
          mosqueName: result.mosqueName ?? widget.mosqueName ?? 'your mosque',
          newStreak: result.newStreak ?? 1,
          distanceMeters: result.distanceMeters,
        );
      case CheckInStatus.tooFar:
        await TooFarFromMosqueDialog.show(
          context,
          mosqueName: result.mosqueName ?? widget.mosqueName ?? 'your mosque',
          distanceMeters: result.distanceMeters ?? 0,
        );
      case CheckInStatus.alreadyCheckedIn:
      case CheckInStatus.outsideFajrWindow:
      case CheckInStatus.noMosque:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.message)));
      case CheckInStatus.locationError:
      case CheckInStatus.error:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: AppColors.error,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(fajrScheduleProvider).asData?.value;
    final now = ref.watch(liveClockProvider).asData?.value ?? DateTime.now();
    final checkedIn =
        ref.watch(hasCheckedInTodayProvider).asData?.value ?? false;

    final isDuringFajr =
        schedule != null && schedule.phaseAt(now) == FajrPhase.duringFajr;
    final isAwake = _optimisticAwake ?? widget.isAwakeToday;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: isDuringFajr
          ? _MosqueCheckInButton(
              key: const ValueKey('mosque_checkin_btn'),
              checkedIn: checkedIn,
              isBusy: _isBusy,
              mosqueName: widget.mosqueName,
              onTap: checkedIn ? null : _handleMosqueCheckIn,
            )
          : _AwakeToggleButton(
              key: const ValueKey('awake_toggle_btn'),
              isAwake: isAwake,
              isBusy: _isBusy,
              onTap: () => _handleAwakeToggle(isAwake),
            ),
    );
  }
}

class _AwakeToggleButton extends StatelessWidget {
  const _AwakeToggleButton({
    super.key,
    required this.isAwake,
    required this.isBusy,
    required this.onTap,
  });

  final bool isAwake;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: isBusy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
        decoration: BoxDecoration(
          gradient: isAwake
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF059669),
                    AppColors.emerald,
                  ],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.emerald,
                    Color(0xFF34D399),
                  ],
                ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isAwake
                ? AppColors.warmGold.withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.25),
            width: isAwake ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (isAwake ? AppColors.warmGold : AppColors.emerald)
                  .withValues(alpha: isAwake ? 0.34 : 0.42),
              blurRadius: isAwake ? 22 : 26,
              spreadRadius: isAwake ? 0 : 1,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: isAwake ? 0.24 : 0.2),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: isBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isAwake
                          ? Icons.check_circle_rounded
                          : Icons.wb_sunny_rounded,
                      size: 28,
                      color: isAwake ? const Color(0xFFFEF3C7) : Colors.white,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAwake ? "Alhamdulillah, I'm Awake! ☀️" : "I'm Awake! ☀️",
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isAwake
                        ? 'Marked awake for Fajr today • Tap to undo'
                        : 'Tap once to let brothers know you are up',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isAwake
                  ? Icons.verified_rounded
                  : Icons.arrow_forward_ios_rounded,
              size: isAwake ? 24 : 18,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ],
        ),
      ),
    );
  }
}

class _MosqueCheckInButton extends StatelessWidget {
  const _MosqueCheckInButton({
    super.key,
    required this.checkedIn,
    required this.isBusy,
    required this.mosqueName,
    required this.onTap,
  });

  final bool checkedIn;
  final bool isBusy;
  final String? mosqueName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: isBusy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
        decoration: BoxDecoration(
          gradient: checkedIn
              ? const LinearGradient(
                  colors: [AppColors.midnightTeal, AppColors.midnightTealLight],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emeraldDark, AppColors.emerald],
                ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: checkedIn
                ? AppColors.emerald.withValues(alpha: 0.6)
                : AppColors.warmGold.withValues(alpha: 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: (checkedIn ? AppColors.midnightTeal : AppColors.emerald)
                  .withValues(alpha: 0.36),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: isBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      checkedIn
                          ? Icons.verified_rounded
                          : Icons.mosque_rounded,
                      size: 28,
                      color: checkedIn ? AppColors.emerald : Colors.white,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    checkedIn
                        ? 'Checked-in at Mosque ✓'
                        : 'Check-in at Mosque 🕌',
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    checkedIn
                        ? 'Fajr attendance recorded${mosqueName != null ? ' • $mosqueName' : ''}'
                        : 'Fajr is active! Tap to record your jama\'ah check-in',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
            if (!checkedIn)
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: Colors.white.withValues(alpha: 0.9),
              ),
          ],
        ),
      ),
    );
  }
}
