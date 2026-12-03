import 'package:material_ui/material_ui.dart';

import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_theme.dart';

/// Celebratory dialog displayed when a user successfully checks in at their
/// mosque within 100 meters during Fajr time.
class CheckInSuccessDialog extends StatelessWidget {
  const CheckInSuccessDialog({
    super.key,
    required this.mosqueName,
    required this.newStreak,
    this.distanceMeters,
  });

  final String mosqueName;
  final int newStreak;
  final double? distanceMeters;

  static Future<void> show(
    BuildContext context, {
    required String mosqueName,
    required int newStreak,
    double? distanceMeters,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => CheckInSuccessDialog(
        mosqueName: mosqueName,
        newStreak: newStreak,
        distanceMeters: distanceMeters,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: AppColors.offWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emerald, AppColors.emeraldDark],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emerald.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.mosque_rounded,
                size: 38,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Alhamdulillah! 🕌',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.midnightTeal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Your Fajr attendance at $mosqueName has been verified and recorded.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.warmGoldSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.warmGold.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.warmGold,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$newStreak ${newStreak == 1 ? 'Day' : 'Days'} Fajr Streak!',
                    style: textTheme.titleMedium?.copyWith(
                      color: const Color(0xFF92400E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (distanceMeters != null) ...[
              const SizedBox(height: 12),
              Text(
                'GPS verified • ${LocationService.formatDistance(distanceMeters!)} from mosque',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.emeraldDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('May Allah Accept'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Friendly dialog displayed when the user is farther than 100 m from their mosque.
class TooFarFromMosqueDialog extends StatelessWidget {
  const TooFarFromMosqueDialog({
    super.key,
    required this.mosqueName,
    required this.distanceMeters,
  });

  final String mosqueName;
  final double distanceMeters;

  static Future<void> show(
    BuildContext context, {
    required String mosqueName,
    required double distanceMeters,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TooFarFromMosqueDialog(
        mosqueName: mosqueName,
        distanceMeters: distanceMeters,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final formattedDistance = LocationService.formatDistance(distanceMeters);

    return Dialog(
      backgroundColor: AppColors.offWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.warmGoldSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.directions_walk_rounded,
                size: 34,
                color: AppColors.warmGold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Almost There!',
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.midnightTeal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You are currently $formattedDistance away from $mosqueName.',
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.midnightTeal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'GPS check-in unlocks when you are within 100 m of the mosque. Tap Check-in again once you arrive!',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Got It'),
            ),
          ],
        ),
      ),
    );
  }
}
