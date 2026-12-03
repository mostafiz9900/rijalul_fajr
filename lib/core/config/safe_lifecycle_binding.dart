import 'package:flutter/widgets.dart';

/// Custom [WidgetsFlutterBinding] that normalizes direct [AppLifecycleState]
/// jumps into valid single-step Flutter lifecycle transitions.
///
/// Why this is needed:
/// `zego_plugin_adapter` (used by `zego_uikit_prebuilt_call`) overrides
/// `SystemChannels.lifecycle.setMessageHandler` and calls
/// `WidgetsBinding.instance.handleAppLifecycleStateChanged(state)` directly,
/// bypassing Flutter's `ServicesBinding._generateStateTransitions`.
/// On Flutter 3.13+, jumping directly from `inactive -> paused` (skipping
/// `hidden`) or dispatching duplicate states (`paused -> paused`) causes
/// `AppLifecycleListener` to throw:
/// `Invalid state transition from AppLifecycleState.inactive to AppLifecycleState.paused`.
class SafeLifecycleWidgetsFlutterBinding extends WidgetsFlutterBinding {
  static SafeLifecycleWidgetsFlutterBinding? _instance;

  /// Must be called as the very first line of `main()` before any plugin calls
  /// `WidgetsFlutterBinding.ensureInitialized()`.
  static WidgetsBinding ensureInitialized() {
    _instance ??= SafeLifecycleWidgetsFlutterBinding();
    return WidgetsBinding.instance;
  }

  /// Computes the valid step-by-step [AppLifecycleState] path from [from] to [to],
  /// matching Flutter's `ServicesBinding._generateStateTransitions`.
  @visibleForTesting
  static List<AppLifecycleState> computeTransitions(
    AppLifecycleState? from,
    AppLifecycleState to,
  ) {
    if (from == to) {
      return const <AppLifecycleState>[];
    }
    if (from == null) {
      return <AppLifecycleState>[to];
    }

    const order = AppLifecycleState.values;
    final fromIndex = order.indexOf(from);
    final toIndex = order.indexOf(to);
    final steps = <AppLifecycleState>[];

    if (to == AppLifecycleState.detached) {
      // Must pass through remaining states down to paused before detached
      for (var i = fromIndex + 1; i < order.length; i++) {
        steps.add(order[i]);
      }
      steps.add(AppLifecycleState.detached);
    } else if (fromIndex > toIndex) {
      // Moving back toward resumed (e.g., paused -> hidden -> inactive -> resumed)
      for (var i = fromIndex - 1; i >= toIndex; i--) {
        steps.add(order[i]);
      }
    } else {
      // Moving forward toward paused (e.g., inactive -> hidden -> paused)
      for (var i = fromIndex + 1; i <= toIndex; i++) {
        steps.add(order[i]);
      }
    }

    return steps;
  }

  @override
  void handleAppLifecycleStateChanged(AppLifecycleState state) {
    final steps = computeTransitions(lifecycleState, state);
    for (final step in steps) {
      super.handleAppLifecycleStateChanged(step);
    }
  }
}
