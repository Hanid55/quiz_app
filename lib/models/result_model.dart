class ResultModel {
  final int? id;
  final int studentId;
  final int quizId;
  final int score;
  final int totalMarks;
  final int timeTakenSeconds;
  final String attemptedAt;
  final String? quizTitle;
  final String? studentName;

  ResultModel({
    this.id,
    required this.studentId,
    required this.quizId,
    required this.score,
    required this.totalMarks,
    required this.timeTakenSeconds,
    required this.attemptedAt,
    this.quizTitle,
    this.studentName,
  });

  factory ResultModel.fromMap(Map<String, dynamic> map) {
    return ResultModel(
      id: map['id'],
      studentId: map['student_id'],
      quizId: map['quiz_id'],
      score: map['score'],
      totalMarks: map['total_marks'],
      timeTakenSeconds: map['time_taken_seconds'],
      attemptedAt: map['attempted_at'],
      quizTitle: map['quiz_title'],
      studentName: map['student_name'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'student_id': studentId,
      'quiz_id': quizId,
      'score': score,
      'total_marks': totalMarks,
      'time_taken_seconds': timeTakenSeconds,
      'attempted_at': attemptedAt,
    };
  }

  double get percentage => totalMarks == 0 ? 0 : (score / totalMarks) * 100;

  String get grade {
    if (percentage >= 90) return 'A+';
    if (percentage >= 80) return 'A';
    if (percentage >= 70) return 'B';
    if (percentage >= 60) return 'C';
    if (percentage >= 50) return 'D';
    return 'F';
  }

  String get formattedTime {
    final minutes = timeTakenSeconds ~/ 60;
    final seconds = timeTakenSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}