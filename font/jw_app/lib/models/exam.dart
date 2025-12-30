class Exam {
  final String courseName;
  final String examDate;
  final String examTime;
  final String location;
  final String seatNumber;
  final String examType;

  Exam({
    required this.courseName,
    required this.examDate,
    required this.examTime,
    required this.location,
    required this.seatNumber,
    required this.examType,
  });

  factory Exam.fromJson(Map<String, dynamic> json) => Exam(
    courseName: json['course_name'] ?? '',
    examDate: json['exam_date'] ?? '',
    examTime: json['exam_time'] ?? '',
    location: json['location'] ?? '未指定',
    seatNumber: json['seat_number'] ?? '未分配',
    examType: json['exam_type'] ?? '未指定',
  );
}