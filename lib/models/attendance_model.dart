class AttendanceModel {
  const AttendanceModel({
    required this.id,
    required this.userId,
    required this.mosqueId,
    required this.date,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String mosqueId;
  final String date;
  final DateTime createdAt;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      mosqueId: json['mosque_id'] as String,
      date: json['date'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }
}
