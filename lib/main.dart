import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';

import 'core/config/env.dart';
import 'core/config/safe_lifecycle_binding.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/auth_gate.dart';

/// Global navigator key required by ZegoCloud for incoming wake-up call overlays.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  SafeLifecycleWidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Supabase
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  // 2. Initialize local Fajr Adhan & Wake-up Alarm notifications
  await NotificationService().init();

  // 2. Register navigatorKey & system calling UI for ZegoCloud invitations
  ZegoUIKitPrebuiltCallInvitationService().setNavigatorKey(navigatorKey);
  ZegoUIKitPrebuiltCallInvitationService().useSystemCallingUI([
    ZegoUIKitSignalingPlugin(),
  ]);

  runApp(
    const ProviderScope(
      child: RijalulFajrApp(),
    ),
  );
}

class RijalulFajrApp extends StatelessWidget {
  const RijalulFajrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rijalul Fajr',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}
