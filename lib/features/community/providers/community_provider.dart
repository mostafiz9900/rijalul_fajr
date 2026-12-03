import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/supabase_provider.dart';
import '../../../models/community_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/community_repository.dart';

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository(ref.watch(supabaseClientProvider));
});

final myCommunitiesProvider = FutureProvider<List<CommunityModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(communityRepositoryProvider).fetchMyCommunities(user.id);
});

final publicCommunitiesProvider =
    FutureProvider<List<CommunityModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(communityRepositoryProvider).fetchPublicCommunities(user.id);
});

final communityMembersProvider =
    FutureProvider.family<List<CommunityMemberItem>, String>(
  (ref, communityId) async {
    return ref
        .watch(communityRepositoryProvider)
        .fetchCommunityMembers(communityId);
  },
);

class CommunityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<CommunityModel?> createCommunity({
    required String name,
    required String description,
    required bool isPublic,
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return null;

    state = const AsyncLoading();
    CommunityModel? created;
    final result = await AsyncValue.guard(() async {
      created = await ref.read(communityRepositoryProvider).createCommunity(
            userId: user.id,
            name: name,
            description: description,
            isPublic: isPublic,
          );
      ref.invalidate(myCommunitiesProvider);
      ref.invalidate(publicCommunitiesProvider);
    });
    if (!ref.mounted) return null;
    state = result;
    return result.hasError ? null : created;
  }

  Future<bool> joinPublicCommunity(String communityId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(communityRepositoryProvider).joinPublicCommunity(
            communityId: communityId,
            userId: user.id,
          );
      ref.invalidate(myCommunitiesProvider);
      ref.invalidate(publicCommunitiesProvider);
      ref.invalidate(communityMembersProvider(communityId));
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<String?> joinByInviteCode(String code) async {
    state = const AsyncLoading();
    String? joinedId;
    final result = await AsyncValue.guard(() async {
      joinedId =
          await ref.read(communityRepositoryProvider).joinByInviteCode(code);
      ref.invalidate(myCommunitiesProvider);
      ref.invalidate(publicCommunitiesProvider);
    });
    if (!ref.mounted) return null;
    state = result;
    return result.hasError ? null : joinedId;
  }

  Future<String?> addMemberByPhone({
    required String communityId,
    required String phone,
  }) async {
    state = const AsyncLoading();
    String? addedName;
    final result = await AsyncValue.guard(() async {
      addedName = await ref.read(communityRepositoryProvider).addMemberByPhone(
            communityId: communityId,
            phone: phone,
          );
      ref.invalidate(communityMembersProvider(communityId));
      ref.invalidate(myCommunitiesProvider);
    });
    if (!ref.mounted) return null;
    state = result;
    return result.hasError ? null : addedName;
  }

  Future<bool> leaveCommunity(String communityId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;

    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(communityRepositoryProvider).leaveCommunity(
            communityId: communityId,
            userId: user.id,
          );
      ref.invalidate(myCommunitiesProvider);
      ref.invalidate(publicCommunitiesProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }

  Future<bool> deleteCommunity(String communityId) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      await ref.read(communityRepositoryProvider).deleteCommunity(communityId);
      ref.invalidate(myCommunitiesProvider);
      ref.invalidate(publicCommunitiesProvider);
    });
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}

final communityControllerProvider =
    AsyncNotifierProvider<CommunityController, void>(CommunityController.new);
