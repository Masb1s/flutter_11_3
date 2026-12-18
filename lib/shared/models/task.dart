class Task {
  final int? id;
  final int userId;
  final String title;
  final bool completed;

  Task({
    this.id,
    required this.userId,
    required this.title,
    this.completed = false,
  });

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: (json['id'] as num?)?.toInt(),
        userId: (json['userId'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        completed: json['completed'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'completed': completed,
      };

  Task copyWith({
    int? id,
    int? userId,
    String? title,
    bool? completed,
  }) =>
      Task(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        title: title ?? this.title,
        completed: completed ?? this.completed,
      );
}

enum TaskFilter { all, active, completed }