import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../models/community_model.dart';
import '../../providers/community_provider.dart';
import 'community_detail_screen.dart';

class CommunitiesScreen extends ConsumerStatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  ConsumerState<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends ConsumerState<CommunitiesScreen> {
  int _selectedTab = 0; // 0 = My Circles, 1 = Public Circles
  String _searchQuery = '';
  String? _joiningId;

  Future<void> _openCreateCommunitySheet() async {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    final created = await showModalBottomSheet<CommunityModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var isPublic = true;
        var isCreating = false;
        String? errorMsg;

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
                      'Create Fajr Community',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Start a Fajr wake-up circle for your family, friends, campus, or neighborhood.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      enabled: !isCreating,
                      decoration: const InputDecoration(
                        labelText: 'Community Name',
                        hintText: 'e.g., Dhanmondi Fajr Brothers',
                        prefixIcon: Icon(Icons.groups_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      enabled: !isCreating,
                      decoration: const InputDecoration(
                        labelText: 'Description (Optional)',
                        hintText: 'Waking each other up for Fajr every day',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeTrackColor: AppColors.emerald,
                        title: const Text('Public Community'),
                        subtitle: Text(
                          isPublic
                              ? 'Anyone can discover and join this circle'
                              : 'Private — invite only via code or phone number',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: isPublic,
                        onChanged: isCreating
                            ? null
                            : (v) => setModalState(() => isPublic = v),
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
                      onPressed: isCreating
                          ? null
                          : () async {
                              if (nameController.text.trim().isEmpty) {
                                setModalState(
                                  () => errorMsg = 'Please enter a community name.',
                                );
                                return;
                              }
                              setModalState(() {
                                isCreating = true;
                                errorMsg = null;
                              });
                              final comm = await ref
                                  .read(communityControllerProvider.notifier)
                                  .createCommunity(
                                    name: nameController.text,
                                    description: descController.text,
                                    isPublic: isPublic,
                                  );
                              if (!sheetContext.mounted) return;
                              if (comm != null) {
                                Navigator.of(sheetContext).pop(comm);
                              } else {
                                setModalState(() {
                                  isCreating = false;
                                  errorMsg = 'Could not create community. Try again.';
                                });
                              }
                            },
                      child: isCreating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Create Community'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    nameController.dispose();
    descController.dispose();

    if (created != null && mounted) {
      setState(() => _selectedTab = 0);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CommunityDetailScreen(community: created),
        ),
      );
    }
  }

  Future<void> _openJoinByCodeSheet() async {
    final codeController = TextEditingController();
    final joinedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var joining = false;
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
                      'Join Private Circle',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Enter the 6-character invite code shared by your family or community admin.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      autofocus: true,
                      enabled: !joining,
                      decoration: const InputDecoration(
                        labelText: 'Invite Code',
                        hintText: 'e.g., A1B2C3',
                        prefixIcon: Icon(Icons.key_rounded),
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
                      onPressed: joining
                          ? null
                          : () async {
                              setModalState(() {
                                joining = true;
                                errorMsg = null;
                              });
                              final id = await ref
                                  .read(communityControllerProvider.notifier)
                                  .joinByInviteCode(codeController.text);
                              if (!sheetContext.mounted) return;
                              if (id != null) {
                                Navigator.of(sheetContext).pop(id);
                              } else {
                                setModalState(() {
                                  joining = false;
                                  errorMsg = 'Invalid invite code. Please check and retry.';
                                });
                              }
                            },
                      child: joining
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Join Community'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    codeController.dispose();

    if (joinedId != null && mounted) {
      setState(() => _selectedTab = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Joined private community!')),
      );
    }
  }

  Future<void> _joinPublic(CommunityModel community) async {
    setState(() => _joiningId = community.id);
    final ok = await ref
        .read(communityControllerProvider.notifier)
        .joinPublicCommunity(community.id);
    if (!mounted) return;
    setState(() => _joiningId = null);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Joined ${community.name}!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final myCommunitiesAsync = ref.watch(myCommunitiesProvider);
    final publicCommunitiesAsync = ref.watch(publicCommunitiesProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.emerald,
        foregroundColor: Colors.white,
        onPressed: _openCreateCommunitySheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Circle'),
      ),
      body: Column(
        children: [
          // Dawn Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 14,
              20,
              18,
            ),
            decoration: const BoxDecoration(
              gradient: AppTheme.dawnHeaderGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fajr Communities',
                          style: textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Family, friends, campus & neighborhood circles',
                          style: textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Join with Invite Code',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _openJoinByCodeSheet,
                      icon: const Icon(Icons.key_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TabPill(
                          label: 'My Circles',
                          selected: _selectedTab == 0,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _TabPill(
                          label: 'Public Circles',
                          selected: _selectedTab == 1,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (_selectedTab == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: TextField(
                onChanged: (v) =>
                    setState(() => _searchQuery = v.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search public Fajr communities...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),

          Expanded(
            child: _selectedTab == 0
                ? _buildMyCircles(myCommunitiesAsync)
                : _buildPublicCircles(publicCommunitiesAsync),
          ),
        ],
      ),
    );
  }

  Widget _buildMyCircles(AsyncValue<List<CommunityModel>> asyncData) {
    return RefreshIndicator(
      color: AppColors.emerald,
      onRefresh: () async {
        ref.invalidate(myCommunitiesProvider);
        await ref.read(myCommunitiesProvider.future);
      },
      child: asyncData.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => const ShimmerBox(
            width: double.infinity,
            height: 82,
            borderRadius: 16,
          ),
        ),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(myCommunitiesProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (communities) {
          if (communities.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: AppTheme.softCardDecoration(),
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.groups_rounded,
                          size: 32,
                          color: AppColors.emeraldDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No circles joined yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Create a private Fajr circle for family & friends or join a public community nearby.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _openCreateCommunitySheet,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Create Your First Circle'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _openJoinByCodeSheet,
                        icon: const Icon(Icons.key_rounded),
                        label: const Text('Join with Invite Code'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
            itemCount: communities.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) {
              final c = communities[index];
              return _CommunityCard(
                community: c,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CommunityDetailScreen(community: c),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPublicCircles(AsyncValue<List<CommunityModel>> asyncData) {
    return RefreshIndicator(
      color: AppColors.emerald,
      onRefresh: () async {
        ref.invalidate(publicCommunitiesProvider);
        await ref.read(publicCommunitiesProvider.future);
      },
      child: asyncData.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => const ShimmerBox(
            width: double.infinity,
            height: 82,
            borderRadius: 16,
          ),
        ),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(publicCommunitiesProvider),
            child: const Text('Retry'),
          ),
        ),
        data: (communities) {
          final filtered = _searchQuery.isEmpty
              ? communities
              : communities
                  .where(
                    (c) =>
                        c.name.toLowerCase().contains(_searchQuery) ||
                        c.description.toLowerCase().contains(_searchQuery),
                  )
                  .toList();

          if (filtered.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'No public communities found yet. Be the first to create one!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) {
              final c = filtered[index];
              return _CommunityCard(
                community: c,
                isJoining: _joiningId == c.id,
                onJoinTap: c.isJoined ? null : () => _joinPublic(c),
                onTap: c.isJoined
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CommunityDetailScreen(community: c),
                          ),
                        )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.offWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? AppColors.midnightTeal : Colors.white,
              ),
        ),
      ),
    );
  }
}

class _CommunityCard extends StatelessWidget {
  const _CommunityCard({
    required this.community,
    this.isJoining = false,
    this.onJoinTap,
    this.onTap,
  });

  final CommunityModel community;
  final bool isJoining;
  final VoidCallback? onJoinTap;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.softCardDecoration(),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: community.isPublic
                    ? AppColors.emeraldSoft
                    : AppColors.warmGoldSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                community.name.isNotEmpty
                    ? community.name[0].toUpperCase()
                    : 'C',
                style: textTheme.titleLarge?.copyWith(
                  color: community.isPublic
                      ? AppColors.emeraldDark
                      : const Color(0xFF92400E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    community.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  if (community.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      community.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    '${community.memberCount} ${community.memberCount == 1 ? 'member' : 'members'} • ${community.isPublic ? 'Public' : 'Private'}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (onJoinTap != null)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(74, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: isJoining ? null : onJoinTap,
                child: isJoining
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Join'),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}
