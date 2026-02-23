import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:metadiario/services/database_service.dart';
import 'package:metadiario/models/goal_model.dart';
import 'package:metadiario/models/habit_model.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({Key? key}) : super(key: key);

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<List<Goal>> _goalsFuture;
  late Future<List<Habit>> _habitsFuture;
  late Future<Map<int, int>> _streaksFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _goalsFuture = DatabaseService().getGoals();
      _habitsFuture = DatabaseService().getHabits();
      _streaksFuture = _loadStreaks();
    });
  }

  Future<Map<int, int>> _loadStreaks() async {
    final habits = await DatabaseService().getHabits();
    Map<int, int> streaks = {};
    for (var habit in habits) {
      if (habit.id != null) {
        streaks[habit.id!] = await DatabaseService().getCurrentStreak(habit.id!);
      }
    }
    return streaks;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Metas completadas vs activas',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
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
                  int completed = goals.where((g) => g.isCompleted).length;
                  int active = goals.length - completed;
                  return Column(
                    children: [
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sections: [
                              PieChartSectionData(
                                value: completed.toDouble(),
                                title: 'Completadas',
                                color: Colors.green,
                                radius: 80,
                              ),
                              PieChartSectionData(
                                value: active.toDouble(),
                                title: 'Activas',
                                color: Colors.blue,
                                radius: 80,
                              ),
                            ],
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatCard('Completadas', completed, Colors.green),
                          _buildStatCard('Activas', active, Colors.blue),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 40),
              const Text(
                'Rachas de hábitos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              FutureBuilder<List<Habit>>(
                future: _habitsFuture,
                builder: (context, habitSnapshot) {
                  if (habitSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (habitSnapshot.hasError) {
                    return Center(child: Text('Error: ${habitSnapshot.error}'));
                  }
                  final habits = habitSnapshot.data ?? [];
                  if (habits.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No hay hábitos creados.'),
                      ),
                    );
                  }
                  return FutureBuilder<Map<int, int>>(
                    future: _streaksFuture,
                    builder: (context, streakSnapshot) {
                      if (streakSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (streakSnapshot.hasError) {
                        return Center(child: Text('Error: ${streakSnapshot.error}'));
                      }
                      final streaks = streakSnapshot.data ?? {};
                      return Column(
                        children: habits.map((habit) {
                          int streak = streaks[habit.id] ?? 0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(habit.name),
                              subtitle: Text('Racha actual: $streak días'),
                              trailing: Icon(
                                Icons.local_fire_department,
                                color: streak > 0 ? Colors.orange : Colors.grey,
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, int value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
            ),
            Text(label),
          ],
        ),
      ),
    );
  }
}