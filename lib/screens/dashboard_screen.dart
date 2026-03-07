import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:metadiario/services/database_service.dart';
import 'package:metadiario/services/notification_service.dart';
import 'package:metadiario/models/goal_model.dart';
import 'package:metadiario/models/habit_model.dart';
import 'package:metadiario/screens/goal_detail_screen.dart';
import 'package:metadiario/screens/add_edit_goal_screen.dart';
import 'package:metadiario/screens/add_edit_habit_screen.dart';
import 'package:metadiario/screens/statistics_screen.dart';
import 'package:metadiario/widgets/progress_bar.dart';
import 'package:metadiario/providers/theme_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<List<Goal>> _goalsFuture;
  late Future<List<Habit>> _habitsFuture;
  Map<int, bool> _habitCompletedToday = {};

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _goalsFuture = DatabaseService().getGoals();
      _habitsFuture = DatabaseService().getHabits();
    });
    _loadHabitStatus();
  }

  Future<void> _loadHabitStatus() async {
    final habits = await DatabaseService().getHabits();
    Map<int, bool> status = {};
    for (var habit in habits) {
      if (habit.id != null) {
        bool completed = await DatabaseService().isHabitCompleted(habit.id!);
        status[habit.id!] = completed;
      }
    }
    setState(() {
      _habitCompletedToday = status;
    });
  }

  Future<double> _calculateGoalProgress(Goal goal) async {
    return await DatabaseService().getGoalProgress(goal.id!, goal.targetValue ?? 0);
  }

  Future<void> _toggleHabit(Habit habit, bool? value) async {
    if (habit.id == null) return;
    if (value == true && !_habitCompletedToday[habit.id]!) {
      await DatabaseService().completeHabit(habit.id!);
      setState(() {
        _habitCompletedToday[habit.id!] = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('¡${habit.name} marcado como completado!')),
      );
    } else if (value == false && _habitCompletedToday[habit.id]!) {
      await DatabaseService().uncompleteHabit(habit.id!);
      setState(() {
        _habitCompletedToday[habit.id!] = false;
      });
    }
  }

  Future<void> _editHabit(Habit habit) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditHabitScreen(habit: habit),
      ),
    );
    _refreshData();
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar hábito'),
        content: Text('¿Eliminar el hábito "${habit.name}"?'),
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
      if (habit.reminderTime != null) {
        await NotificationService().cancelHabitNotification(habit.id!);
      }
      await DatabaseService().deleteHabit(habit.id!);
      _refreshData();
    }
  }

  Future<void> _testImmediateNotification() async {
    await NotificationService().showImmediateNotification();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('🔔 Notificación inmediata enviada (debería aparecer ahora)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MetaDiario'),
        actions: [
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return IconButton(
                icon: Icon(
                  themeProvider.themeMode == ThemeMode.dark
                      ? Icons.light_mode
                      : Icons.dark_mode,
                ),
                onPressed: () {
                  final isDark = themeProvider.themeMode != ThemeMode.dark;
                  themeProvider.toggleTheme(isDark);
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StatisticsScreen()),
              ).then((_) => _refreshData());
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active),
            onPressed: _testImmediateNotification,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refreshData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  _getMotivationalPhrase(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Metas activas',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<Goal>>(
                future: _goalsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  final goals = snapshot.data ?? [];
                  final activeGoals = goals.where((g) => !g.isCompleted).toList();
                  if (activeGoals.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No tienes metas activas. ¡Crea una!'),
                      ),
                    );
                  }
                  return Column(
                    children: activeGoals.map((goal) {
                      return FutureBuilder<double>(
                        future: _calculateGoalProgress(goal),
                        builder: (context, progressSnapshot) {
                          double progress = progressSnapshot.data ?? 0.0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Color(goal.color),
                                child: Text(goal.icon),
                              ),
                              title: Text(goal.title),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  ProgressBar(
                                    progress: progress,
                                    color: Color(goal.color),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    goal.type == 'quantity'
                                        ? 'Progreso: ${(progress * 100).toStringAsFixed(1)}% (${goal.targetValue} ${goal.unit ?? ''})'
                                        : progress > 0 ? 'Completado' : 'Pendiente',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GoalDetailScreen(goal: goal),
                                  ),
                                ).then((_) => _refreshData());
                              },
                            ),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),
              const Text(
                'Hábitos de hoy',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<Habit>>(
                future: _habitsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  final habits = snapshot.data ?? [];
                  final today = DateTime.now().weekday;
                  final todayHabits = habits.where((h) {
                    return h.isActive && h.daysOfWeek.contains(today);
                  }).toList();
                  if (todayHabits.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No hay hábitos para hoy. ¡Agrega uno!'),
                      ),
                    );
                  }
                  return Column(
                    children: todayHabits.map((habit) {
                      bool isCompleted = _habitCompletedToday[habit.id] ?? false;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 4),
                        child: GestureDetector(
                          onLongPress: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (ctx) => SafeArea(
                                child: Wrap(
                                  children: [
                                    ListTile(
                                      leading: const Icon(Icons.edit),
                                      title: const Text('Editar hábito'),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _editHabit(habit);
                                      },
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.delete, color: Colors.red),
                                      title: const Text(
                                        'Eliminar hábito',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _deleteHabit(habit);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          child: CheckboxListTile(
                            title: Text(habit.name),
                            subtitle: Text(habit.description),
                            value: isCompleted,
                            onChanged: (value) => _toggleHabit(habit, value),
                            secondary: const Icon(Icons.alarm),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => _showAddOptions(context),
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.flag),
                title: const Text('Nueva meta'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddEditGoalScreen()),
                  ).then((_) => _refreshData());
                },
              ),
              ListTile(
                leading: const Icon(Icons.repeat),
                title: const Text('Nuevo hábito'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddEditHabitScreen()),
                  ).then((_) => _refreshData());
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _getMotivationalPhrase() {
    final phrases = [
      'Cada pequeño paso cuenta.',
      'Hoy es un nuevo comienzo.',
      'Tú puedes con esto y más.',
      'La constancia es la clave.',
      'Un día a la vez.',
    ];
    return phrases[DateTime.now().day % phrases.length];
  }
}