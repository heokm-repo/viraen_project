class Region {
  final String id; // region_id
  final String fullName; // full_name
  final String eupMyeonDong; // 읍면동

  Region({required this.id, required this.fullName, required this.eupMyeonDong});

  factory Region.fromJson(Map<String, dynamic> json) {
    return Region(
      id: json['region_id'],
      fullName: json['full_name'],
      eupMyeonDong: json['eup_myeon_dong'],
    );
  }
}