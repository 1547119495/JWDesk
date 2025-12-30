// lib/models/grade.dart
class Grade {
  final String courseName;
  final String score;

  Grade({
    required this.courseName,
    required this.score,
  });

  factory Grade.fromJson(Map<String, dynamic> json) {
    return Grade(
      courseName: json['course_name'] ?? '',
      score: json['score'] ?? '',
    );
  }
}