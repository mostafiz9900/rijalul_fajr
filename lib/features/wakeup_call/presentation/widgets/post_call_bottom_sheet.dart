import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../providers/wakeup_call_provider.dart';

/// Post-call bottom sheet asking "Did they wake up?" (Yes, Awake / No Answer)
/// and persisting the outcome to Supabase (`profiles` + `call_logs`).
class PostCallOutcomeBottomSheet extends ConsumerStatefulWidget {
  const PostCallOutcomeBottomSheet({
    super.key,
    required this.callLogId,
    required this.receiverId,
    required this.receiverName,
  });

  final String callLogId;
  final String receiverId;
  final String receiverName;

  static Future<bool?> show(
    BuildContext context, {
    required String callLogId,
    required String receiverId,
    required String receiverName,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PostCallOutcomeBottomSheet(
        callLogId: callLogId,
        receiverId: receiverId,
        receiverName: receiverName,
      ),
    );
  }

  @override
  ConsumerState<PostCallOutcomeBottomSheet> createState() =>
      _PostCallOutcomeBottomSheetState();
}

class _PostCallOutcomeBottomSheetState
    extends ConsumerState<PostCallOutcomeBottomSheet> {
  bool _isSubmitting = false;
  bool? _selectedChoice;
  String? _errorText;

  Future<void> _submit(bool didWakeUp) async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _selectedChoice = didWakeUp;
      _errorText = null;
    });

    final ok = await ref
        .read(wakeupCallControllerProvider.notifier)
        .submitCallOutcome(
          callLogId: widget.callLogId,
          receiverId: widget.receiverId,
          didWakeUp: didWakeUp,
        );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(didWakeUp);
    } else {
      setState(() {
        _isSubmitting = false;
        _selectedChoice = null;
        _errorText = 'Could not update wake-up status. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.warmGoldSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.wb_sunny_rounded,
                  size: 30,
                  color: AppColors.warmGold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Did they wake up?',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Confirm if ${widget.receiverName} answered and woke up for Fajr. Confirming updates their status and adds to your wake-up calls count.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorText!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 22),

            // Yes, Awake
            FilledButton.icon(
              onPressed: _isSubmitting ? null : () => _submit(true),
              icon: _isSubmitting && _selectedChoice == true
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_rounded),
              label: const Text('Yes, Awake ☀️'),
            ),
            const SizedBox(height: 12),

            // No Answer
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : () => _submit(false),
              icon: _isSubmitting && _selectedChoice == false
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.phone_missed_rounded),
              label: const Text('No Answer 😴'),
            ),
          ],
        ),
      ),
    );
  }
}
