import 'package:flutter/material.dart';
import 'package:metadiario/models/habit_model.dart';
import 'package:metadiario/services/database_service.dart';
import 'package:metadiario/services/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';

class AddEditHabitScreen extends StatefulWidget {
  final Habit? habit;

  const AddEditHabitScreen({Key? key, this.habit}) : super(key: key);

  @override
  State<AddEditHabitScreen> createState() => _AddEditHabitScreenState();
}

class _AddEditHabitScreenState extends State<AddEditHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  List<int> _selectedDays = [];
  TimeOfDay? _reminderTime;
  bool _isActive = true;
  bool _isSaving = false;

  final List<String> _weekDays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  final List<int> _dayValues = [1, 2, 3, 4, 5, 6, 7];

  @override
  void initState() {
    super.initState();
    if (widget.habit != null) {
      _nameController.text = widget.habit!.name;
      _descController.text = widget.habit!.description;
      _selectedDays = List.from(widget.habit!.daysOfWeek);
      _reminderTime = widget.habit!.reminderTime;
      _isActive = widget.habit!.isActive;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveHabit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    if (!_formKey.currentState!.validate()) {
      setState(() => _isSaving = false);
      return;
    }
    if (_selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos un día')),
      );
      setState(() => _isSaving = false);
      return;
    }

    _formKey.currentState!.save();

    try {
      final habit = Habit(
        id: widget.habit?.id,
        name: _nameController.text,
        description: _descController.text,
        daysOfWeek: _selectedDays,
        reminderTime: _reminderTime,
        isActive: _isActive,
      );

      debugPrint('🔵 Intentando guardar hábito: ${habit.name}');

      // Verificar permiso si hay recordatorio
      if (_reminderTime != null && _isActive) {
        bool hasPermission = await NotificationService().requestExactAlarmPermission();
        if (!hasPermission) {
          bool? goToSettings;
          if (mounted) {
            goToSettings = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Permiso necesario'),
                content: const Text(
                    'Para programar recordatorios exactos, necesitas conceder permiso en Ajustes. '
                    '¿Quieres abrir Ajustes?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancelar'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Ir a Ajustes'),
                  ),
                ],
              ),
            );
          }
          if (goToSettings == true && mounted) {
            await openAppSettings();
          }
        }
      }

      if (widget.habit == null) {
        int newId = await DatabaseService().insertHabit(habit);
        if (_reminderTime != null && _isActive) {
          try {
            await NotificationService().scheduleDailyHabitNotification(
                  habitId: newId,
                  habitName: habit.name,
                  time: _reminderTime!,
                );
          } catch (e) {
            debugPrint('❌ Error al programar notificación: $e');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('No se pudo programar recordatorio: ${e.toString()}')),
              );
            }
          }
        }
        debugPrint('✅ Hábito insertado correctamente con id: $newId');
      } else {
        await DatabaseService().updateHabit(habit);
        await NotificationService().cancelHabitNotification(habit.id!);
        if (_reminderTime != null && _isActive) {
          try {
            await NotificationService().scheduleDailyHabitNotification(
                  habitId: habit.id!,
                  habitName: habit.name,
                  time: _reminderTime!,
                );
          } catch (e) {
            debugPrint('❌ Error al programar notificación: $e');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('No se pudo programar recordatorio: ${e.toString()}')),
              );
            }
          }
        }
        debugPrint('✅ Hábito actualizado correctamente');
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('❌ Error al guardar: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit == null ? 'Nuevo Hábito' : 'Editar Hábito'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Requerido' : null,
              ),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(labelText: 'Descripción'),
              ),
              const SizedBox(height: 16),
              const Text('Días de la semana:'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: List.generate(7, (index) {
                  final day = _dayValues[index];
                  final isSelected = _selectedDays.contains(day);
                  return FilterChip(
                    label: Text(_weekDays[index]),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                      });
                    },
                  );
                }),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text(_reminderTime == null
                    ? 'Sin recordatorio'
                    : 'Recordatorio: ${_reminderTime!.format(context)}'),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: _reminderTime ?? TimeOfDay.now(),
                  );
                  if (time != null) {
                    setState(() => _reminderTime = time);
                  }
                },
              ),
              SwitchListTile(
                title: const Text('Activo'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saveHabit,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}