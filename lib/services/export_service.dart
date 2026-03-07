import 'dart:io';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:metadiario/services/database_service.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  Future<void> exportHabitsToCsv() async {
    final db = await DatabaseService().database;

    // Obtener todos los hábitos y completaciones
    final habits = await db.query('habits');
    final completions = await db.query(
      'habit_completions',
      orderBy: 'date DESC', // Ordenar por fecha descendente (más reciente primero)
    );

    // Obtener rachas actuales para cada hábito
    Map<int, int> streaks = {};
    for (var habit in habits) {
      final id = habit['id'] as int;
      streaks[id] = await DatabaseService().getCurrentStreak(id);
    }

    // Construir CSV
    List<List<dynamic>> rows = [];
    
    // Cabecera mejorada
    rows.add([
      'ID Hábito',
      'Nombre Hábito',
      'Fecha Completado (dd/mm/yyyy)',
      'Racha Actual (días)'
    ]);

    // Mapa de hábitos por ID para acceso rápido
    final habitMap = {for (var h in habits) h['id']: h['name']};

    // Datos
    for (var completion in completions) {
      final habitId = completion['habitId'] as int?;
      if (habitId == null) continue;
      
      final habitName = habitMap[habitId] ?? 'Desconocido';
      final dateStr = completion['date'] as String? ?? '';
      
      // Formatear fecha a dd/mm/yyyy
      String formattedDate = dateStr;
      if (dateStr.isNotEmpty && dateStr.contains('-')) {
        try {
          final parts = dateStr.split('-');
          if (parts.length == 3) {
            formattedDate = '${parts[2]}/${parts[1]}/${parts[0]}'; // dd/mm/yyyy
          }
        } catch (_) {}
      }
      
      final streak = streaks[habitId] ?? 0;
      
      rows.add([habitId, habitName, formattedDate, streak]);
    }

    // Agregar fila de resumen (totales por hábito)
    rows.add([]); // línea en blanco
    rows.add(['RESUMEN', '', '', '']);
    rows.add(['Hábito', 'Total Completaciones', '', '']);
    
    // Calcular totales por hábito
    Map<int, int> totals = {};
    for (var completion in completions) {
      final habitId = completion['habitId'] as int?;
      if (habitId != null) {
        totals[habitId] = (totals[habitId] ?? 0) + 1;
      }
    }
    
    // Agregar totales ordenados por nombre
    final sortedHabits = habits.map((h) => h['name'] as String).toList()..sort();
    final habitIdByName = {for (var h in habits) h['name']: h['id']};
    
    for (var habitName in sortedHabits) {
      final id = habitIdByName[habitName];
      if (id != null) {
        final total = totals[id] ?? 0;
        rows.add([habitName, total, '', '']);
      }
    }

    // Convertir a CSV
    String csv = const ListToCsvConverter().convert(rows);

    // Guardar archivo temporal
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/metadiario_export_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(csv);

    // Compartir
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Exportación de MetaDiario - Historial de hábitos',
    );
  }
}