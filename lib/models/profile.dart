class Profile {
  const Profile({
    required this.id,
    required this.studentNo,
    required this.fullName,
    required this.facultyId,
    required this.role,
    required this.totalPoints,
  });

  final String id;
  final String studentNo;
  final String fullName;
  final int? facultyId;
  final String role;
  final int totalPoints;

  bool get isAdmin => role == 'admin';

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      studentNo: map['student_no'] as String? ?? '',
      fullName: map['full_name'] as String? ?? 'Öğrenci',
      facultyId: (map['faculty_id'] as num?)?.toInt(),
      role: map['role'] as String? ?? 'student',
      totalPoints: (map['total_points'] as num?)?.toInt() ?? 0,
    );
  }
}
