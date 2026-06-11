class QuizModel {
  final int? id;
  final String title;
  final String? description;
  final int timeLimitMinutes;
  final bool isActive;
  final int createdBy;
  final String createdAt;

  QuizModel({
    this.id,
    required this.title,
    this.description,
    required this.timeLimitMinutes,
    required this.isActive,
    required this.createdBy,
    required this.createdAt,
  });

  factory QuizModel.fromMap(Map<String, dynamic> map) {
    return QuizModel(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      timeLimitMinutes: map['time_limit_minutes'],
      isActive: map['is_active'] == 1,
      createdBy: map['created_by'],
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'time_limit_minutes': timeLimitMinutes,
      'is_active': isActive ? 1 : 0,
      'created_by': createdBy,
      'created_at': createdAt,
    };
  }

  QuizModel copyWith({
    String? title,
    String? description,
    int? timeLimitMinutes,
    bool? isActive,
  }) {
    return QuizModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      timeLimitMinutes: timeLimitMinutes ?? this.timeLimitMinutes,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }
}