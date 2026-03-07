import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:metadiario/services/database_service.dart';
import 'package:metadiario/services/export_service.dart';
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
  late Future<Map<DateTime, int>> _completionsFuture;
  final DateFormat _dayFormat = DateFormat('E'); // 'Lun', 'Mar', etc.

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
      _completionsFuture = DatabaseService().getCompletedHabitsLast7Days();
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

  Future<void> _exportData() async {
    // Guardamos el messenger antes del await para evitar problemas con el contexto
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ExportService().exportHabitsToCsv();
      messenger.showSnackBar(
        const SnackBar(content: Text('✅ Archivo CSV generado')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error al exportar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _exportData,
            tooltip: 'Exportar a CSV',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadData(),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ========== GRÁFICO DE BARRAS ==========
              const Text(
                'Hábitos completados (últimos 7 días)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              FutureBuilder<Map<DateTime, int>>(
                future: _completionsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final data = snapshot.data!;
                  final sortedKeys = data.keys.toList()..sort();

                  List<BarChartGroupData> barGroups = [];
                  int index = 0;

                  for (var date in sortedKeys) {
                    final count = data[date] ?? 0;
                    barGroups.add(
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: count.toDouble(),
                            color: Theme.of(context).colorScheme.primary,
                            width: 20,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    );
                    index++;
                  }

                  return Column(
                    children: [
                      SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: _getMaxY(data.values) + 1,
                            barTouchData: BarTouchData(
                              enabled: true,
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                  return BarTooltipItem(
                                    '${rod.toY.toInt()} hábitos',
                                    const TextStyle(color: Colors.white),
                                  );
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final index = value.toInt();
                                    if (index < 0 || index >= sortedKeys.length) {
                                      return const Text('');
                                    }
                                    final date = sortedKeys[index];
                                    return Text(_dayFormat.format(date));
                                  },
                                ),
                              ),
                              leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: true),
                              ),
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            gridData: const FlGridData(show: true),
                            barGroups: barGroups,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatCard(
                              'Total',
                              data.values.fold(0, (a, b) => a + b),
                              Colors.blue),
                          _buildStatCard(
                              'Promedio',
                              (data.values.fold(0, (a, b) => a + b) / 7).round(),
                              Colors.green),
                        ],
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 40),

              // ========== METAS ==========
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

              // ========== RACHAS DE HÁBITOS ==========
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
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('$streak días'),
                                  IconButton(
                                    icon: const Icon(Icons.share, size: 20),
                                    onPressed: () {
                                      Share.share(
                                        '🔥 ¡Tengo una racha de $streak días en el hábito "${habit.name}"! #MetaDiario',
                                      );
                                    },
                                  ),
                                ],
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

  double _getMaxY(Iterable<int> values) {
    if (values.isEmpty) return 5.0;
    return values.reduce((a, b) => a > b ? a : b).toDouble();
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