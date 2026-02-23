class ProgressEntry {
  int? id;
  int? goalId;
  int? habitId;
  DateTime date;
  double? value; // para metas de cantidad
  bool completed; // para hábitos (true/false)
  String? note;
  String? photoPath;

  ProgressEntry({
    this.id,
    this.goalId,
    this.habitId,
    required this.date,
    this.value,
    required this.completed,
    this.note,
    this.photoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'goalId': goalId,
      'habitId': habitId,
      'date': date.toIso8601String(),
      'value': value,
      'completed': completed ? 1 : 0,
      'note': note,
      'photoPath': photoPath,
    };
  }

  factory ProgressEntry.fromMap(Map<String, dynamic> map) {
    return ProgressEntry(
      id: map['id'],
      goalId: map['goalId'],
      habitId: map['habitId'],
      date: DateTime.parse(map['date']),
      value: map['value'],
      completed: map['completed'] == 1,
      note: map['note'],
      photoPath: map['photoPath'],
    );
  }
}