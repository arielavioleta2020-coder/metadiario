import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/goal_model.dart';
import '../services/database_service.dart';
import '../models/progress_entry.dart';
import 'add_edit_goal_screen.dart';
import 'add_progress_screen.dart';

class GoalDetailScreen extends StatefulWidget {
  final Goal goal;

  const GoalDetailScreen({Key? key, required this.goal}) : super(key: key);

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  late Future<List<ProgressEntry>> _progressFuture;

  @override
  void initState() {
    super.initState();
    _refreshProgress();
  }

  void _refreshProgress() {
    setState(() {
      _progressFuture = DatabaseService().getProgressForGoal(widget.goal.id!);
    });
  }

  Future<void> _shareGoalProgress() async {
    double progress = await DatabaseService().getGoalProgress(
      widget.goal.id!,
      widget.goal.targetValue ?? 0,
    );
    String message = '🎯 Meta: ${widget.goal.title}\n';
    message += 'Progreso: ${(progress * 100).toStringAsFixed(1)}%';
    if (widget.goal.type == 'quantity') {
      message += ' (objetivo: ${widget.goal.targetValue} ${widget.goal.unit})';
    }
    message += '\n¡Sigue así! #MetaDiario';
    await Share.share(message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.goal.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareGoalProgress,
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEditGoalScreen(goal: widget.goal),
                ),
              );
              _refreshProgress();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteGoal,
          ),
        ],
      ),
      body: FutureBuilder<List<ProgressEntry>>(
        future: _progressFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data ?? [];
          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.grey[100],
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Color(widget.goal.color),
                      child: Text(widget.goal.icon),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.goal.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.goal.description.isNotEmpty)
                            Text(widget.goal.description),
                          if (widget.goal.type == 'quantity')
                            Text(
                              'Objetivo: ${widget.goal.targetValue} ${widget.goal.unit ?? ''}',
                            ),
                          if (widget.goal.deadline != null)
                            Text('Fecha límite: ${_formatDate(widget.goal.deadline!)}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? const Center(child: Text('No hay registros aún'))
                    : ListView.builder(
                        itemCount: entries.length,
                        itemBuilder: (ctx, index) {
                          final entry = entries[index];
                          return ListTile(
                            leading: entry.photoPath != null
                                ? const Icon(Icons.image)
                                : const Icon(Icons.note),
                            title: Text(_formatDate(entry.date)),
                            subtitle: entry.note != null ? Text(entry.note!) : null,
                            trailing: entry.value != null
                                ? Text('${entry.value} ${widget.goal.unit ?? ''}')
                                : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddProgressScreen(goal: widget.goal),
            ),
          );
          _refreshProgress();
        },
      ),
    );
  }

  Future<void> _deleteGoal() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar meta'),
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
      await DatabaseService().deleteGoal(widget.goal.id!);
      Navigator.pop(context);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}