import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/goal_model.dart';
import '../models/progress_entry.dart';
import '../services/database_service.dart';

class AddProgressScreen extends StatefulWidget {
  final Goal goal;

  const AddProgressScreen({Key? key, required this.goal}) : super(key: key);

  @override
  State<AddProgressScreen> createState() => _AddProgressScreenState();
}

class _AddProgressScreenState extends State<AddProgressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  double? _value;
  DateTime _selectedDate = DateTime.now();
  String? _photoPath;
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Añadir progreso'), // Título mejorado
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              ListTile(
                title: const Text('Fecha'),
                subtitle: Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() {
                      _selectedDate = date;
                    });
                  }
                },
              ),
              if (widget.goal.type == 'quantity') ...[
                const SizedBox(height: 16),
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Valor (${widget.goal.unit ?? ''})',
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onSaved: (val) => _value = double.tryParse(val ?? ''),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Ingresa el valor';
                    }
                    if (double.tryParse(val) == null) {
                      return 'Número inválido';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Tomar foto'),
              ),
              if (_photoPath != null) ...[
                const SizedBox(height: 8),
                Image.file(
                  File(_photoPath!),
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveProgress,
                child: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      setState(() {
        _photoPath = image.path;
      });
    }
  }

  void _saveProgress() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final entry = ProgressEntry(
        goalId: widget.goal.id!,
        date: _selectedDate,
        value: _value,
        completed: false,
        note: _noteController.text.isEmpty ? null : _noteController.text,
        photoPath: _photoPath,
      );

      try {
        await DatabaseService().insertProgressEntry(entry);
        Navigator.pop(context, true); // Devuelve true para indicar éxito
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }
}