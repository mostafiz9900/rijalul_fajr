import 'package:material_ui/material_ui.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';

/// In-app 1-on-1 voice call screen powered by ZegoCloud (`zego_uikit_prebuilt_call`).
/// Pops with `true` when the call ends so the caller is prompted with the
/// "Did they wake up?" outcome sheet.
class ActiveCallScreen extends StatelessWidget {
  const ActiveCallScreen({
    super.key,
    required this.callId,
    required this.callerId,
    required this.callerName,
    required this.receiverName,
  });

  final String callId;
  final String callerId;
  final String callerName;
  final String receiverName;

  bool get _hasZegoCredentials =>
      Env.zegoAppId != 0 && Env.zegoAppSign.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!_hasZegoCredentials) {
      return _MissingZegoCredentialsFallback(receiverName: receiverName);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && context.mounted) {
          Navigator.of(context).pop(true);
        }
      },
      child: SafeArea(
        child: ZegoUIKitPrebuiltCall(
          appID: Env.zegoAppId,
          appSign: Env.zegoAppSign,
          userID: callerId,
          userName: callerName.trim().isEmpty ? 'Brother' : callerName.trim(),
          callID: callId,
          config: ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall()
            ..turnOnCameraWhenJoining = false
            ..turnOnMicrophoneWhenJoining = true
            ..useSpeakerWhenJoining = false,
          events: ZegoUIKitPrebuiltCallEvents(
            onCallEnd: (ZegoCallEndEvent event, VoidCallback defaultAction) {
              if (context.mounted) {
                Navigator.of(context).pop(true);
              } else {
                defaultAction.call();
              }
            },
          ),
        ),
      ),
    );
  }
}

/// Graceful dev-mode call UI shown when ZegoCloud credentials have not yet been
/// passed via `--dart-define`, allowing full end-to-end testing of the call log
/// and post-call outcome bottom sheet.
class _MissingZegoCredentialsFallback extends StatelessWidget {
  const _MissingZegoCredentialsFallback({required this.receiverName});

  final String receiverName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 48),
        decoration: const BoxDecoration(
          gradient: AppTheme.dawnHeaderGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.emerald.withValues(alpha: 0.2),
                  border: Border.all(
                    color: AppColors.emerald.withValues(alpha: 0.6),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.phone_in_talk_rounded,
                  size: 42,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Calling $receiverName...',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.warmGold.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'Configure ZEGO_APP_ID and ZEGO_APP_SIGN via --dart-define for live ZegoCloud audio. Tap End Call below to test the wake-up outcome flow.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(200, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.call_end_rounded),
                label: const Text('End Call'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
