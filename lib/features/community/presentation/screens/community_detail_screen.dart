import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../models/community_model.dart';
import '../../../../models/profile_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../wakeup_call/presentation/screens/active_call_screen.dart';
import '../../../wakeup_call/presentation/widgets/post_call_bottom_sheet.dart';
import '../../../wakeup_call/providers/wakeup_call_provider.dart';
import '../../providers/community_provider.dart';

class CommunityDetailScreen extends ConsumerStatefulWidget {
  const CommunityDetailScreen({
    super.key,
    required this.community,
  });

  final CommunityModel community;

  @override
  ConsumerState<CommunityDetailScreen> createState() =>
      _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends ConsumerState<CommunityDetailScreen> {
  String? _callingUserId;

  Future<void> _callMember(
    ProfileModel receiver, {
    List<ProfileModel>? sequentialQueue,
  }) async {
    if (_callingUserId != null) return;
    final caller = ref.read(currentProfileProvider).asData?.value;
    if (caller == null) return;

    setState(() => _callingUserId = receiver.id);
    final callLog = await ref
        .read(wakeupCallControllerProvider.notifier)
        .startCallLog(receiver: receiver);

    if (!mounted) return;
    setState(() => _callingUserId = null);

    if (callLog == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not initiate call. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final ended = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => ActiveCallScreen(
          callId: callLog.id,
          callerId: caller.id,
          callerName: caller.name,
          receiverName: receiver.name,
        ),
      ),
    );

    if (!mounted || ended != true) return;

    final didWakeUp = await PostCallOutcomeBottomSheet.show(
      context,
      callLogId: callLog.id,
      receiverId: receiver.id,
      receiverName: receiver.name,
    );

    if (!mounted || didWakeUp == null) return;

    ref.invalidate(communityMembersProvider(widget.community.id));

    final nextQueue =
        sequentialQueue?.where((m) => m.id != receiver.id).toList();
    final nextMember = nextQueue?.firstOrNull;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: Duration(seconds: nextMember != null ? 6 : 4),
          content: Text(
            didWakeUp
                ? 'JazakAllah Khair! ${receiver.name} is awake (+10 pts).'
                : 'Logged as No Answer for ${receiver.name}.',
          ),
          action: nextMember != null
              ? SnackBarAction(
                  label: 'Call Next',
                  textColor: AppColors.warmGold,
                  onPressed: () => _callMember(
                    nextMember,
                    sequentialQueue: nextQueue,
                  ),
                )
              : null,
        ),
      );
  }

  Future<void> _shareInvite() async {
    final c = widget.community;
    await SharePlus.instance.share(
      ShareParams(
        text: 'Join my Fajr wake-up circle "${c.name}" on Rijalul Fajr! '
            'Open the Communities tab -> Join with Code and enter: ${c.inviteCode}',
        subject: 'Join ${c.name} on Rijalul Fajr',
      ),
    );
  }

  Future<void> _openAddByPhoneSheet() async {
    final phoneController = TextEditingController();
    final addedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var isAdding = false;
        String? errorMsg;
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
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
                      'Add Member by Phone',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter the phone number registered on Rijalul Fajr. If they haven\'t signed up yet, share your invite code instead.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      autofocus: true,
                      enabled: !isAdding,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'e.g., +880 17XXXXXXXX',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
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
                      onPressed: isAdding
                          ? null
                          : () async {
                              setModalState(() {
                                isAdding = true;
                                errorMsg = null;
                              });
                              final name = await ref
                                  .read(communityControllerProvider.notifier)
                                  .addMemberByPhone(
                                    communityId: widget.community.id,
                                    phone: phoneController.text,
                                  );
                              if (!sheetContext.mounted) return;
                              if (name != null) {
                                Navigator.of(sheetContext).pop(name);
                              } else {
                                final err = ref
                                    .read(communityControllerProvider)
                                    .error;
                                setModalState(() {
                                  isAdding = false;
                                  errorMsg = err
                                          ?.toString()
                                          .replaceAll('PostgrestException(message: ', '')
                                          .split(',')
                                          .first ??
                                      'No registered user found with this phone.';
                                });
                              }
                            },
                      child: isAdding
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Add Member'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    phoneController.dispose();

    if (addedName != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$addedName added to ${widget.community.name}!')),
      );
    }
  }

  Future<void> _confirmDeleteOrLeave(bool isAdmin) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isAdmin ? 'Delete Community?' : 'Leave Community?'),
        content: Text(
          isAdmin
              ? 'This permanently removes "${widget.community.name}" for all members.'
              : 'You will stop appearing in "${widget.community.name}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(88, 40),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isAdmin ? 'Delete' : 'Leave'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = isAdmin
        ? await ref
            .read(communityControllerProvider.notifier)
            .deleteCommunity(widget.community.id)
        : await ref
            .read(communityControllerProvider.notifier)
            .leaveCommunity(widget.community.id);

    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final myProfile = ref.watch(currentProfileProvider).asData?.value;
    final currentUserId = myProfile?.id;
    final myGender = myProfile?.gender ?? 'male';
    final isAdmin = widget.community.createdBy == currentUserId;
    final membersAsync = ref.watch(communityMembersProvider(widget.community.id));
    final textTheme = Theme.of(context).textTheme;

    final callableMembers = (membersAsync.asData?.value ?? const <CommunityMemberItem>[])
        .map((e) => e.profile)
        .where(
          (p) =>
              p.id != currentUserId &&
              !p.isAwakeForToday &&
              p.isAvailableForCall &&
              p.gender == myGender,
        )
        .toList();

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      appBar: AppBar(
        title: Text(widget.community.name),
        actions: [
          IconButton(
            tooltip: 'Share Invite Code',
            onPressed: _shareInvite,
            icon: const Icon(Icons.share_rounded),
          ),
          if (isAdmin)
            IconButton(
              tooltip: 'Add Member by Phone',
              onPressed: _openAddByPhoneSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.emerald,
        onRefresh: () async {
          ref.invalidate(communityMembersProvider(widget.community.id));
          await ref.read(communityMembersProvider(widget.community.id).future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            // Community Info + Invite Code Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: AppTheme.softCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: widget.community.isPublic
                              ? AppColors.emeraldSoft
                              : AppColors.warmGoldSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          widget.community.isPublic
                              ? 'Public Circle'
                              : 'Private Circle',
                          style: textTheme.labelSmall?.copyWith(
                            color: widget.community.isPublic
                                ? AppColors.emeraldDark
                                : const Color(0xFF92400E),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: widget.community.inviteCode),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Invite code ${widget.community.inviteCode} copied!',
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.dawnCanvas,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Code: ${widget.community.inviteCode}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.midnightTeal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.copy_rounded,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.community.description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.community.description,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // "Start Fajr Wake-up" Campaign Banner
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: callableMembers.isEmpty
                  ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'All available members in this circle are already awake!',
                          ),
                        ),
                      );
                    }
                  : () => _callMember(
                        callableMembers.first,
                        sequentialQueue: callableMembers,
                      ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.emeraldDark, AppColors.emerald],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.emerald.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.wb_twilight_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Start Fajr Wake-up',
                            style: textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            callableMembers.isEmpty
                                ? 'Everyone available is awake today'
                                : '${callableMembers.length} sleeping • Call one by one & record results',
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Members List
            Text('Members', style: textTheme.titleMedium),
            const SizedBox(height: 10),
            membersAsync.when(
              loading: () => const Column(
                children: [
                  ShimmerBox(width: double.infinity, height: 80, borderRadius: 16),
                  SizedBox(height: 10),
                  ShimmerBox(width: double.infinity, height: 80, borderRadius: 16),
                ],
              ),
              error: (e, _) => Text('Failed to load members: $e'),
              data: (members) => Column(
                children: [
                  for (final item in members) ...[
                    _CommunityMemberCard(
                      item: item,
                      isCurrentUser: item.profile.id == currentUserId,
                      canCall: item.profile.id != currentUserId &&
                          !item.profile.isAwakeForToday &&
                          item.profile.isAvailableForCall &&
                          item.profile.gender == myGender,
                      isCalling: _callingUserId == item.profile.id,
                      onCall: () => _callMember(item.profile),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Delete / Leave Button
            OutlinedButton.icon(
              onPressed: () => _confirmDeleteOrLeave(isAdmin),
              icon: Icon(
                isAdmin ? Icons.delete_outline_rounded : Icons.exit_to_app_rounded,
                color: AppColors.error,
              ),
              label: Text(
                isAdmin ? 'Delete Community' : 'Leave Community',
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityMemberCard extends StatelessWidget {
  const _CommunityMemberCard({
    required this.item,
    required this.isCurrentUser,
    required this.canCall,
    required this.isCalling,
    required this.onCall,
  });

  final CommunityMemberItem item;
  final bool isCurrentUser;
  final bool canCall;
  final bool isCalling;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final profile = item.profile;
    final awake = profile.isAwakeForToday;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.softCardDecoration(
        borderColor: awake ? AppColors.emerald.withValues(alpha: 0.35) : null,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor:
                awake ? AppColors.emeraldSoft : AppColors.midnightTeal,
            child: Text(
              profile.name.isNotEmpty ? profile.name[0].toUpperCase() : 'R',
              style: textTheme.titleSmall?.copyWith(
                color: awake ? AppColors.midnightTeal : Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.name.isEmpty ? 'Member' : profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (item.isAdmin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmGoldSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Admin',
                          style: textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF92400E),
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '🔥 ${profile.currentStreak}d streak • ⭐ ${profile.totalFajrDays} Fajr days',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (awake)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Awake ☀️',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.emeraldDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (canCall)
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.emerald,
                foregroundColor: Colors.white,
              ),
              onPressed: isCalling ? null : onCall,
              icon: isCalling
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.call_rounded, size: 20),
            )
          else
            Text(
              isCurrentUser ? 'You' : 'Resting',
              style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }
}
