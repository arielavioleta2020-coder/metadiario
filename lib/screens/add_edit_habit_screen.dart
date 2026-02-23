import 'package:flutter/material.dart';
import 'package:metadiario/models/habit_model.dart';
import 'package:metadiario/services/database_service.dart';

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
  bool _isSaving = false; // Control para evitar múltiples envíos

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
    if (_isSaving) return; // Evita doble clic
    setState(() => _isSaving = true);

    // Validaciones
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

      print('🔵 Intentando guardar hábito: ${habit.name}');

      if (widget.habit == null) {
        await DatabaseService().insertHabit(habit);
        print('✅ Hábito insertado correctamente');
      } else {
        await DatabaseService().updateHabit(habit);
        print('✅ Hábito actualizado correctamente');
      }

      Navigator.pop(context, true); // Indicar éxito
    } catch (e) {
      print('❌ Error al guardar: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
      setState(() => _isSaving = false);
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
                onPressed: _isSaving ? null : _saveHabit,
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