import 'package:flutter/material.dart';
import '../models/habit_model.dart';
import '../services/database_service.dart';
import 'add_edit_habit_screen.dart';

class HabitDetailScreen extends StatefulWidget {
  final Habit habit;

  const HabitDetailScreen({Key? key, required this.habit}) : super(key: key);

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late Future<int> _streakFuture;

  final List<String> _dayNames = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  void initState() {
    super.initState();
    _loadStreak();
  }

  void _loadStreak() {
    setState(() {
      _streakFuture = DatabaseService().getCurrentStreak(widget.habit.id!);
    });
  }

  Future<void> _deleteHabit() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar hábito'),
        content: const Text('¿Estás seguro? Se perderán todos los registros.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseService().deleteHabit(widget.habit.id!);
      Navigator.pop(context);
    }
  }

  String _formatReminderTime(TimeOfDay? time) {
    if (time == null) return 'Sin recordatorio';
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEditHabitScreen(habit: widget.habit),
                ),
              );
              _loadStreak(); // refrescar racha si cambió
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteHabit,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.habit.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (widget.habit.description.isNotEmpty)
                      Text(widget.habit.description),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Días: ${widget.habit.daysOfWeek.map((d) => _dayNames[d-1]).join(', ')}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 16),
                        const SizedBox(width: 8),
                        Text('Recordatorio: ${_formatReminderTime(widget.habit.reminderTime)}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.toggle_on, size: 16),
                        const SizedBox(width: 8),
                        Text('Estado: ${widget.habit.isActive ? 'Activo' : 'Inactivo'}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FutureBuilder<int>(
                  future: _streakFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final streak = snapshot.data ?? 0;
                    return Row(
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          color: streak > 0 ? Colors.orange : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Racha actual: $streak ${streak == 1 ? 'día' : 'días'}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}