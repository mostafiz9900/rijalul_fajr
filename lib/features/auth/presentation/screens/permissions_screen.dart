import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/theme/app_theme.dart';

/// Guided Permission Health screen (inspired by the reference app) so users
/// never miss a Fajr wake-up call, Adhan alert, or 100 m mosque check-in.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  PermissionStatus _locationStatus = PermissionStatus.denied;
  PermissionStatus _microphoneStatus = PermissionStatus.denied;
  PermissionStatus _notificationStatus = PermissionStatus.denied;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatuses();
    }
  }

  Future<void> _checkStatuses() async {
    final results = await Future.wait([
      Permission.locationWhenInUse.status,
      Permission.microphone.status,
      Permission.notification.status,
    ]);
    if (!mounted) return;
    setState(() {
      _locationStatus = results[0];
      _microphoneStatus = results[1];
      _notificationStatus = results[2];
      _loading = false;
    });
  }

  Future<void> _requestPermission(Permission permission) async {
    final status = await permission.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    await _checkStatuses();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      appBar: AppBar(title: const Text('App Permissions')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppTheme.dawnHeaderGradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          color: AppColors.emerald,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Never Miss a Fajr Call',
                              style: textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Grant these permissions so wake-up calls, Fajr alerts, and GPS check-in work reliably.',
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _PermissionTile(
                  icon: Icons.location_on_rounded,
                  title: 'Location (GPS)',
                  subtitle:
                      'Calculates exact Fajr times, pins mosques, and verifies 100 m mosque check-in.',
                  granted: _locationStatus.isGranted,
                  permanentlyDenied: _locationStatus.isPermanentlyDenied,
                  onTap: () => _requestPermission(Permission.locationWhenInUse),
                ),
                const SizedBox(height: 12),
                _PermissionTile(
                  icon: Icons.mic_rounded,
                  title: 'Microphone',
                  subtitle:
                      'Required for in-app ZegoCloud community wake-up audio calls.',
                  granted: _microphoneStatus.isGranted,
                  permanentlyDenied: _microphoneStatus.isPermanentlyDenied,
                  onTap: () => _requestPermission(Permission.microphone),
                ),
                const SizedBox(height: 12),
                _PermissionTile(
                  icon: Icons.notifications_active_rounded,
                  title: 'Notifications',
                  subtitle:
                      'Delivers Fajr Adhan alerts, pre-Fajr alarms, and incoming wake-up calls.',
                  granted: _notificationStatus.isGranted,
                  permanentlyDenied: _notificationStatus.isPermanentlyDenied,
                  onTap: () => _requestPermission(Permission.notification),
                ),
                const SizedBox(height: 22),
                OutlinedButton.icon(
                  onPressed: openAppSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Open Device App Settings'),
                ),
              ],
            ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.permanentlyDenied,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final bool permanentlyDenied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.softCardDecoration(
        borderColor: granted ? AppColors.emerald.withValues(alpha: 0.4) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: granted ? AppColors.emeraldSoft : AppColors.dawnCanvas,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: granted ? AppColors.emeraldDark : AppColors.midnightTeal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (granted)
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.emerald,
              size: 28,
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(76, 38),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onTap,
              child: Text(permanentlyDenied ? 'Settings' : 'Allow'),
            ),
        ],
      ),
    );
  }
}
