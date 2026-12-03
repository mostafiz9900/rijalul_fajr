import 'profile_model.dart';

class CommunityModel {
  const CommunityModel({
    required this.id,
    required this.name,
    required this.description,
    required this.isPublic,
    required this.inviteCode,
    required this.createdBy,
    required this.createdAt,
    this.memberCount = 0,
    this.isJoined = false,
  });

  final String id;
  final String name;
  final String description;
  final bool isPublic;
  final String inviteCode;
  final String createdBy;
  final DateTime createdAt;
  final int memberCount;
  final bool isJoined;

  factory CommunityModel.fromJson(
    Map<String, dynamic> json, {
    int memberCount = 0,
    bool isJoined = false,
  }) {
    return CommunityModel(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      isPublic: (json['is_public'] as bool?) ?? true,
      inviteCode: (json['invite_code'] as String?) ?? '',
      createdBy: json['created_by'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : DateTime.now(),
      memberCount: memberCount,
      isJoined: isJoined,
    );
  }
}

class CommunityMemberItem {
  const CommunityMemberItem({
    required this.profile,
    required this.role,
    required this.joinedAt,
  });

  final ProfileModel profile;
  final String role;
  final DateTime joinedAt;

  bool get isAdmin => role == 'admin';
}
