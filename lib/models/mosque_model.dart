class MosqueModel {
  const MosqueModel({
    required this.id,
    required this.name,
    required this.area,
    required this.latitude,
    required this.longitude,
    this.createdBy,
  });

  final String id;
  final String name;
  final String area;
  final double latitude;
  final double longitude;
  final String? createdBy;

  factory MosqueModel.fromJson(Map<String, dynamic> json) {
    return MosqueModel(
      id: json['id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      createdBy: json['created_by'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'area': area,
      'latitude': latitude,
      'longitude': longitude,
      if (createdBy != null) 'created_by': createdBy,
    };
  }
}
