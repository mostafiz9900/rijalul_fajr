import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';

import '../config/env.dart';

/// Manages ZegoCloud Call Invitation initialization lifecycle for the signed-in user.
class ZegoCallService {
  String? _initializedUserId;

  bool get hasValidCredentials =>
      Env.zegoAppId != 0 && Env.zegoAppSign.isNotEmpty;

  Future<void> initForUser({
    required String userId,
    required String userName,
  }) async {
    if (!hasValidCredentials) {
      debugPrint(
        '[ZegoCallService] Skipping Zego init: pass --dart-define=ZEGO_APP_ID=... '
        '--dart-define=ZEGO_APP_SIGN=...',
      );
      return;
    }

    if (_initializedUserId == userId) return;

    await ZegoUIKitPrebuiltCallInvitationService().init(
      appID: Env.zegoAppId,
      appSign: Env.zegoAppSign,
      userID: userId,
      userName: userName.trim().isEmpty ? 'Brother' : userName.trim(),
      plugins: [ZegoUIKitSignalingPlugin()],
    );
    _initializedUserId = userId;
  }

  Future<void> uninit() async {
    if (_initializedUserId == null) return;
    await ZegoUIKitPrebuiltCallInvitationService().uninit();
    _initializedUserId = null;
  }
}

final zegoCallServiceProvider = Provider<ZegoCallService>((ref) {
  return ZegoCallService();
});
