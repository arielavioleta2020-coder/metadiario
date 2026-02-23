class Goal {
  int? id;
  String title;
  String description;
  String type; // 'quantity' o 'boolean'
  double? targetValue; // para tipo quantity
  String? unit; // ej: 'libros', 'km', 'veces'
  DateTime? deadline;
  int color; // valor entero de Color
  String icon; // nombre del icono (opcional)
  DateTime createdAt;
  bool isCompleted;

  Goal({
    this.id,
    required this.title,
    this.description = '',
    required this.type,
    this.targetValue,
    this.unit,
    this.deadline,
    this.color = 0xFF2196F3, // azul por defecto
    this.icon = '🎯',
    DateTime? createdAt,
    this.isCompleted = false,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type,
      'targetValue': targetValue,
      'unit': unit,
      'deadline': deadline?.toIso8601String(),
      'color': color,
      'icon': icon,
      'createdAt': createdAt.toIso8601String(),
      'isCompleted': isCompleted ? 1 : 0,
    };
  }

  factory Goal.fromMap(Map<String, dynamic> map) {
    return Goal(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      type: map['type'],
      targetValue: map['targetValue'],
      unit: map['unit'],
      deadline: map['deadline'] != null ? DateTime.parse(map['deadline']) : null,
      color: map['color'],
      icon: map['icon'],
      createdAt: DateTime.parse(map['createdAt']),
      isCompleted: map['isCompleted'] == 1,
    );
  }
}