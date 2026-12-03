import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../../models/mosque_model.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../mosque/providers/mosque_provider.dart';
import '../../data/attendance_repository.dart';
import '../../providers/attendance_provider.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _period = 'month'; // 'today' | 'month' | 'all'
  String _scope = 'mosque'; // 'mosque' | 'global'

  LeaderboardQuery get _query => (scope: _scope, period: _period);

  Future<void> _refresh() async {
    ref.invalidate(leaderboardProvider(_query));
    await ref.read(leaderboardProvider(_query).future);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final currentUserId = profile?.id;
    final AsyncValue<MosqueModel?> mosqueAsync = profile?.mosqueId != null
        ? ref.watch(mosqueByIdProvider(profile!.mosqueId!))
        : const AsyncData<MosqueModel?>(null);
    final mosque = mosqueAsync.asData?.value;

    final leaderboardAsync = ref.watch(leaderboardProvider(_query));
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      body: RefreshIndicator(
        color: AppColors.emerald,
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Deep Midnight Teal Header
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.paddingOf(context).top + 14,
                  20,
                  20,
                ),
                decoration: const BoxDecoration(
                  gradient: AppTheme.dawnHeaderGradient,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Leaderboard',
                                style: textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _scope == 'mosque' && mosque != null
                                    ? '${mosque.name} • ${mosque.area}'
                                    : 'Global Rijalul Fajr Rankings',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Scope Toggle: Mosque / Global
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ScopeChip(
                                label: 'Mosque',
                                selected: _scope == 'mosque',
                                onTap: () => setState(() => _scope = 'mosque'),
                              ),
                              _ScopeChip(
                                label: 'Global',
                                selected: _scope == 'global',
                                onTap: () => setState(() => _scope = 'global'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Period Tabs: Today | This Month | All-Time
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _PeriodTab(
                              label: 'Today',
                              selected: _period == 'today',
                              onTap: () => setState(() => _period = 'today'),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _PeriodTab(
                              label: 'This Month',
                              selected: _period == 'month',
                              onTap: () => setState(() => _period = 'month'),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _PeriodTab(
                              label: 'All-Time',
                              selected: _period == 'all',
                              onTap: () => setState(() => _period = 'all'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Body Content
            leaderboardAsync.when(
              loading: () => const SliverPadding(
                padding: EdgeInsets.all(20),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      ShimmerBox(
                        width: double.infinity,
                        height: 235,
                        borderRadius: 20,
                      ),
                      SizedBox(height: 18),
                      ShimmerBox(
                        width: double.infinity,
                        height: 72,
                        borderRadius: 16,
                      ),
                      SizedBox(height: 10),
                      ShimmerBox(
                        width: double.infinity,
                        height: 72,
                        borderRadius: 16,
                      ),
                    ],
                  ),
                ),
              ),
              error: (_, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: TextButton(
                    onPressed: _refresh,
                    child: const Text('Retry loading leaderboard'),
                  ),
                ),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: AppTheme.softCardDecoration(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.emoji_events_outlined,
                                size: 42,
                                color: AppColors.warmGold,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No rankings yet',
                                style: textTheme.titleLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Wake up for Fajr (+5 pts), check in at your mosque (+15 pts), and wake up brothers (+10 pts) to climb the leaderboard!',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final topThree = entries.take(3).toList();
                final rest = entries.length > 3
                    ? entries.sublist(3)
                    : const <LeaderboardEntry>[];

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _TopThreePodiumCard(
                        topThree: topThree,
                        currentUserId: currentUserId,
                      ),
                      const SizedBox(height: 20),
                      if (rest.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            'Rankings',
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.midnightTeal,
                            ),
                          ),
                        ),
                        for (var i = 0; i < rest.length; i++) ...[
                          _RankedMemberTile(
                            rank: i + 4,
                            entry: rest[i],
                            isCurrentUser: rest[i].userId == currentUserId,
                          ),
                          if (i != rest.length - 1) const SizedBox(height: 10),
                        ],
                      ],
                    ]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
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
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.emerald : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _PeriodTab extends StatelessWidget {
  const _PeriodTab({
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
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.offWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? AppColors.midnightTeal : Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _TopThreePodiumCard extends StatelessWidget {
  const _TopThreePodiumCard({
    required this.topThree,
    required this.currentUserId,
  });

  final List<LeaderboardEntry> topThree;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    final first = topThree.isNotEmpty ? topThree[0] : null;
    final second = topThree.length > 1 ? topThree[1] : null;
    final third = topThree.length > 2 ? topThree[2] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 18),
      decoration: BoxDecoration(
        gradient: AppTheme.dawnHeaderGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.midnightTeal.withValues(alpha: 0.2),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Top Fajr Champions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: second != null
                    ? _PodiumColumn(
                        rank: 2,
                        entry: second,
                        pedestalHeight: 74,
                        accentColor: const Color(0xFFCBD5E1),
                        isCurrentUser: second.userId == currentUserId,
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: first != null
                    ? _PodiumColumn(
                        rank: 1,
                        entry: first,
                        pedestalHeight: 100,
                        accentColor: AppColors.warmGold,
                        isCurrentUser: first.userId == currentUserId,
                        showCrown: true,
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: third != null
                    ? _PodiumColumn(
                        rank: 3,
                        entry: third,
                        pedestalHeight: 58,
                        accentColor: const Color(0xFFD97706),
                        isCurrentUser: third.userId == currentUserId,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.rank,
    required this.entry,
    required this.pedestalHeight,
    required this.accentColor,
    required this.isCurrentUser,
    this.showCrown = false,
  });

  final int rank;
  final LeaderboardEntry entry;
  final double pedestalHeight;
  final Color accentColor;
  final bool isCurrentUser;
  final bool showCrown;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'R';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showCrown)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Icon(
              Icons.workspace_premium_rounded,
              size: 24,
              color: AppColors.warmGold,
            ),
          ),
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: accentColor, width: showCrown ? 2.5 : 2),
          ),
          child: CircleAvatar(
            radius: showCrown ? 25 : 21,
            backgroundColor: Colors.white.withValues(alpha: 0.14),
            child: Text(
              _initials(entry.name),
              style: textTheme.titleSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          isCurrentUser ? '${entry.name.split(' ').first} (You)' : entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: textTheme.labelMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${entry.points} pts',
          style: textTheme.labelSmall?.copyWith(
            color: const Color(0xFFA7F3D0),
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '🔥 ${entry.currentStreak}d • 📞 ${entry.wakeupCallsCount}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          height: pedestalHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accentColor.withValues(alpha: showCrown ? 0.34 : 0.22),
                accentColor.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.45),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '#$rank',
            style: textTheme.headlineSmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankedMemberTile extends StatelessWidget {
  const _RankedMemberTile({
    required this.rank,
    required this.entry,
    required this.isCurrentUser,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool isCurrentUser;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'R';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: AppTheme.softCardDecoration(
        borderColor: isCurrentUser ? AppColors.emerald : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '#$rank',
              style: textTheme.titleSmall?.copyWith(
                color: isCurrentUser
                    ? AppColors.emeraldDark
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          CircleAvatar(
            radius: 20,
            backgroundColor: isCurrentUser
                ? AppColors.emeraldSoft
                : AppColors.dawnCanvas,
            child: Text(
              _initials(entry.name),
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.midnightTeal,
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
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'You',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.emeraldDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '🔥 ${entry.currentStreak}d • 📞 ${entry.wakeupCallsCount} helped',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.warmGoldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${entry.points} pts',
              style: textTheme.labelMedium?.copyWith(
                color: const Color(0xFF92400E),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
