import 'package:flutter/material.dart';
import '../models/goal_model.dart';
import '../services/database_service.dart';

class AddEditGoalScreen extends StatefulWidget {
  final Goal? goal;

  const AddEditGoalScreen({Key? key, this.goal}) : super(key: key);

  @override
  State<AddEditGoalScreen> createState() => _AddEditGoalScreenState();
}

class _AddEditGoalScreenState extends State<AddEditGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  String _type = 'quantity';
  late TextEditingController _targetController;
  late TextEditingController _unitController;
  DateTime? _deadline;
  int _selectedColor = 0xFF2196F3;
  String _selectedIcon = '🎯';

  final List<Color> _colors = [
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.red,
    Colors.teal,
  ];

  final List<String> _icons = ['🎯', '📚', '🏃', '💰', '🧘', '🍎'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.goal?.title ?? '');
    _descriptionController = TextEditingController(text: widget.goal?.description ?? '');
    if (widget.goal != null) {
      _type = widget.goal!.type;
      if (widget.goal!.targetValue != null) {
        _targetController = TextEditingController(text: widget.goal!.targetValue.toString());
      } else {
        _targetController = TextEditingController();
      }
      _unitController = TextEditingController(text: widget.goal?.unit ?? '');
      _deadline = widget.goal?.deadline;
      _selectedColor = widget.goal!.color;
      _selectedIcon = widget.goal!.icon;
    } else {
      _targetController = TextEditingController();
      _unitController = TextEditingController();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.goal == null ? 'Nueva meta' : 'Editar meta'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Título
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Descripción
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Tipo de meta
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(
                  labelText: 'Tipo de meta',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'quantity', child: Text('Por cantidad')),
                  DropdownMenuItem(value: 'boolean', child: Text('Sí/No (completar)')),
                ],
                onChanged: (value) {
                  setState(() {
                    _type = value!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Campos para cantidad
              if (_type == 'quantity') ...[
                TextFormField(
                  controller: _targetController,
                  decoration: const InputDecoration(
                    labelText: 'Valor objetivo',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (_type == 'quantity' && (value == null || value.isEmpty)) {
                      return 'Campo obligatorio';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _unitController,
                  decoration: const InputDecoration(
                    labelText: 'Unidad (ej: libros, km)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Fecha límite
              ListTile(
                title: const Text('Fecha límite (opcional)'),
                subtitle: Text(
                  _deadline != null
                      ? '${_deadline!.day}/${_deadline!.month}/${_deadline!.year}'
                      : 'No definida',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _deadline ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2030),
                  );
                  if (date != null) {
                    setState(() {
                      _deadline = date;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Color
              const Text('Color:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _colors.map((color) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedColor = color.value;
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedColor == color.value
                              ? Colors.black
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Icono
              const Text('Icono:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _icons.map((icon) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIcon = icon;
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _selectedIcon == icon
                            ? Colors.grey[300]
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(child: Text(icon, style: const TextStyle(fontSize: 24))),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // Botón guardar
              ElevatedButton(
                onPressed: _saveGoal,
                child: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveGoal() async {
    if (_formKey.currentState!.validate()) {
      final goal = Goal(
        id: widget.goal?.id,
        title: _titleController.text,
        description: _descriptionController.text,
        type: _type,
        targetValue: _type == 'quantity' ? double.tryParse(_targetController.text) : null,
        unit: _type == 'quantity' ? _unitController.text : null,
        deadline: _deadline,
        color: _selectedColor,
        icon: _selectedIcon,
      );

      if (widget.goal == null) {
        await DatabaseService().insertGoal(goal);
      } else {
        await DatabaseService().updateGoal(goal);
      }

      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }
}
