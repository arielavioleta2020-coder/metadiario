import 'package:flutter/material.dart';

class Habit {
  int? id;
  String name;
  String description;
  List<int> daysOfWeek; // 1=lunes, 7=domingo
  TimeOfDay? reminderTime;
  bool isActive;
  int currentStreak;   // <--- NUEVO
  int longestStreak;   // <--- NUEVO

  Habit({
    this.id,
    required this.name,
    required this.description,
    required this.daysOfWeek,
    this.reminderTime,
    this.isActive = true,
    this.currentStreak = 0,    // valor por defecto
    this.longestStreak = 0,    // valor por defecto
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'daysOfWeek': daysOfWeek.join(','),
      'reminderTime': reminderTime != null
          ? '${reminderTime!.hour}:${reminderTime!.minute}'
          : null,
      'isActive': isActive ? 1 : 0,
      'currentStreak': currentStreak,   // <--- NUEVO
      'longestStreak': longestStreak,   // <--- NUEVO
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      daysOfWeek: (map['daysOfWeek'] as String).split(',').map(int.parse).toList(),
      reminderTime: map['reminderTime'] != null
          ? TimeOfDay(
              hour: int.parse(map['reminderTime'].split(':')[0]),
              minute: int.parse(map['reminderTime'].split(':')[1]),
            )
          : null,
      isActive: map['isActive'] == 1,
      currentStreak: map['currentStreak'] ?? 0,   // <--- NUEVO
      longestStreak: map['longestStreak'] ?? 0,   // <--- NUEVO
    );
  }
}