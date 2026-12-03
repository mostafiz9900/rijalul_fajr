class CallLogModel {
  const CallLogModel({
    required this.id,
    required this.callerId,
    required this.callerName,
    required this.receiverId,
    required this.date,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String callerId;
  final String callerName;
  final String receiverId;
  final String date;
  final String status;
  final DateTime createdAt;

  factory CallLogModel.fromJson(Map<String, dynamic> json) {
    return CallLogModel(
      id: json['id'] as String,
      callerId: json['caller_id'] as String,
      callerName: (json['caller_name'] as String?) ?? 'Brother',
      receiverId: json['receiver_id'] as String,
      date: json['date'] as String,
      status: (json['status'] as String?) ?? 'initiated',
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }
}
