class AttendanceRecord {
  final String courseName;
  final int normal;
  final int late;
  final int earlyLeave;
  final int absent;
  final int leave;

  AttendanceRecord({
    required this.courseName,
    required this.normal,
    required this.late,
    required this.earlyLeave,
    required this.absent,
    required this.leave,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      courseName: json['course_name'] as String? ?? '未知课程',
      normal: json['normal'] is int ? json['normal'] : 0,
      late: json['late'] is int ? json['late'] : 0,
      earlyLeave: json['early_leave'] is int ? json['early_leave'] : 0,
      absent: json['absent'] is int ? json['absent'] : 0,
      leave: json['leave'] is int ? json['leave'] : 0,
    );
  }

  // 可选：计算总次数
  int get total => normal + late + earlyLeave + absent + leave;
}