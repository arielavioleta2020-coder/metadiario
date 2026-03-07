import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/goal_model.dart';
import '../models/habit_model.dart';
import '../models/progress_entry.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    String path = join(await getDatabasesPath(), 'metadiario.db');
    print('📁 Abriendo base de datos en: $path');
    return await openDatabase(
      path,
      version: 3,
      onCreate: (Database db, int version) async {
        print('🆕 Creando base de datos versión $version');
        await _createTables(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        print('🔄 Actualizando base de datos de versión $oldVersion a $newVersion');
        await _upgradeTables(db, oldVersion, newVersion);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE goals(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        type TEXT NOT NULL,
        targetValue REAL,
        unit TEXT,
        deadline TEXT,
        color INTEGER,
        icon TEXT,
        createdAt TEXT NOT NULL,
        isCompleted INTEGER DEFAULT 0
      )
    ''');
    print('✅ Tabla goals creada');

    await db.execute('''
      CREATE TABLE habits(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        daysOfWeek TEXT NOT NULL,
        reminderTime TEXT,
        isActive INTEGER DEFAULT 1,
        currentStreak INTEGER DEFAULT 0,
        longestStreak INTEGER DEFAULT 0
      )
    ''');
    print('✅ Tabla habits creada');

    await db.execute('''
      CREATE TABLE progress_entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goalId INTEGER,
        habitId INTEGER,
        date TEXT NOT NULL,
        value REAL,
        completed INTEGER DEFAULT 0,
        note TEXT,
        photoPath TEXT,
        FOREIGN KEY(goalId) REFERENCES goals(id) ON DELETE CASCADE,
        FOREIGN KEY(habitId) REFERENCES habits(id) ON DELETE CASCADE
      )
    ''');
    print('✅ Tabla progress_entries creada');

    await db.execute('''
      CREATE TABLE habit_completions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habitId INTEGER NOT NULL,
        date TEXT NOT NULL,
        completed INTEGER DEFAULT 1,
        UNIQUE(habitId, date) ON CONFLICT REPLACE,
        FOREIGN KEY(habitId) REFERENCES habits(id) ON DELETE CASCADE
      )
    ''');
    print('✅ Tabla habit_completions creada');
  }

  Future<void> _upgradeTables(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      await db.transaction((txn) async {
        try {
          await txn.execute('ALTER TABLE habits ADD COLUMN currentStreak INTEGER DEFAULT 0');
          await txn.execute('ALTER TABLE habits ADD COLUMN longestStreak INTEGER DEFAULT 0');
        } catch (e) {
          print('⚠️ Columnas ya existían o error: $e');
        }
        await txn.execute('''
          CREATE TABLE IF NOT EXISTS habit_completions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            habitId INTEGER NOT NULL,
            date TEXT NOT NULL,
            completed INTEGER DEFAULT 1,
            UNIQUE(habitId, date) ON CONFLICT REPLACE,
            FOREIGN KEY(habitId) REFERENCES habits(id) ON DELETE CASCADE
          )
        ''');
      });
    }
  }

  // ----- METAS -----
  Future<int> insertGoal(Goal goal) async {
    final db = await database;
    return await db.insert('goals', goal.toMap());
  }

  Future<List<Goal>> getGoals() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('goals');
    return List.generate(maps.length, (i) => Goal.fromMap(maps[i]));
  }

  Future<int> updateGoal(Goal goal) async {
    final db = await database;
    return await db.update(
      'goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<int> deleteGoal(int id) async {
    final db = await database;
    return await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  // ----- HÁBITOS -----
  Future<int> insertHabit(Habit habit) async {
    final db = await database;
    habit.currentStreak = 0;
    habit.longestStreak = 0;
    return await db.insert('habits', habit.toMap());
  }

  Future<List<Habit>> getHabits() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('habits');
    return List.generate(maps.length, (i) => Habit.fromMap(maps[i]));
  }

  Future<int> updateHabit(Habit habit) async {
    final db = await database;
    return await db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<int> deleteHabit(int id) async {
    final db = await database;
    return await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  // ----- COMPLETAR HÁBITO -----
  Future<void> completeHabit(int habitId, {DateTime? date}) async {
    final db = await database;
    final today = date ?? DateTime.now();
    final todayStr = _formatDate(today);

    await db.transaction((txn) async {
      await txn.insert('habit_completions', {
        'habitId': habitId,
        'date': todayStr,
        'completed': 1,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await _updateHabitStreak(txn, habitId, today);
    });
  }

  Future<void> uncompleteHabit(int habitId, {DateTime? date}) async {
    final db = await database;
    final today = date ?? DateTime.now();
    final todayStr = _formatDate(today);

    await db.transaction((txn) async {
      await txn.delete(
        'habit_completions',
        where: 'habitId = ? AND date = ?',
        whereArgs: [habitId, todayStr],
      );
      await _updateHabitStreak(txn, habitId, today);
    });
  }

  Future<bool> isHabitCompleted(int habitId, {DateTime? date}) async {
    final db = await database;
    final targetDate = date ?? DateTime.now();
    final dateStr = _formatDate(targetDate);
    final result = await db.query(
      'habit_completions',
      where: 'habitId = ? AND date = ?',
      whereArgs: [habitId, dateStr],
    );
    return result.isNotEmpty;
  }

  Future<int> getCurrentStreak(int habitId) async {
    final db = await database;
    final result = await db.query(
      'habits',
      columns: ['currentStreak'],
      where: 'id = ?',
      whereArgs: [habitId],
    );
    if (result.isNotEmpty) {
      return result.first['currentStreak'] as int? ?? 0;
    }
    return 0;
  }

  Future<void> _updateHabitStreak(Transaction txn, int habitId, DateTime referenceDate) async {
    final completions = await txn.query(
      'habit_completions',
      where: 'habitId = ?',
      whereArgs: [habitId],
      orderBy: 'date DESC',
    );

    if (completions.isEmpty) {
      await txn.update(
        'habits',
        {'currentStreak': 0},
        where: 'id = ?',
        whereArgs: [habitId],
      );
      return;
    }

    final dates = completions
        .map((e) => DateTime.parse(e['date'] as String))
        .toList()
      ..sort();

    int currentStreak = 0;
    final today = referenceDate.toLocal();
    final todayStr = _formatDate(today);
    final todayCompleted = completions.any((e) => e['date'] == todayStr);

    if (todayCompleted) {
      currentStreak = 1;
      DateTime previousDay = today.subtract(const Duration(days: 1));
      while (dates.contains(previousDay)) {
        currentStreak++;
        previousDay = previousDay.subtract(const Duration(days: 1));
      }
    }

    int longestStreak = 0;
    int tempStreak = 1;
    for (int i = 1; i < dates.length; i++) {
      if (dates[i].difference(dates[i-1]).inDays == 1) {
        tempStreak++;
      } else {
        if (tempStreak > longestStreak) longestStreak = tempStreak;
        tempStreak = 1;
      }
    }
    if (tempStreak > longestStreak) longestStreak = tempStreak;

    await txn.update(
      'habits',
      {
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  // NUEVO MÉTODO PARA OBTENER COMPLETACIONES DE LOS ÚLTIMOS 7 DÍAS
  Future<Map<DateTime, int>> getCompletedHabitsLast7Days() async {
    final db = await database;
    final now = DateTime.now();
    
    // Calcular fecha de hace 7 días (incluyendo hoy)
    final sevenDaysAgo = DateTime(now.year, now.month, now.day - 6);
    
    // Formato para la consulta
    final startDate = _formatDate(sevenDaysAgo);
    final endDate = _formatDate(now);
    
    final result = await db.rawQuery('''
      SELECT date, COUNT(*) as count
      FROM habit_completions
      WHERE date BETWEEN ? AND ?
      GROUP BY date
      ORDER BY date ASC
    ''', [startDate, endDate]);
    
    Map<DateTime, int> counts = {};
    
    // Inicializar todos los días con 0
    for (int i = 0; i < 7; i++) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      counts[DateTime(day.year, day.month, day.day)] = 0;
    }
    
    // Llenar con los datos reales
    for (var row in result) {
      final dateStr = row['date'] as String;
      final count = row['count'] as int;
      final dateParts = dateStr.split('-');
      final date = DateTime(int.parse(dateParts[0]), int.parse(dateParts[1]), int.parse(dateParts[2]));
      counts[date] = count;
    }
    
    return counts;
  }

  // ----- PROGRESS ENTRIES -----
  Future<int> insertProgressEntry(ProgressEntry entry) async {
    final db = await database;
    return await db.insert('progress_entries', entry.toMap());
  }

  Future<List<ProgressEntry>> getProgressForGoal(int goalId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'progress_entries',
      where: 'goalId = ?',
      whereArgs: [goalId],
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) => ProgressEntry.fromMap(maps[i]));
  }

  Future<double> getGoalProgress(int goalId, double targetValue) async {
    final db = await database;
    final result = await db.query(
      'progress_entries',
      where: 'goalId = ?',
      whereArgs: [goalId],
    );
    double total = 0.0;
    for (var map in result) {
      total += (map['value'] as num?)?.toDouble() ?? 0.0;
    }
    if (targetValue <= 0) return 0.0;
    return (total / targetValue).clamp(0.0, 1.0);
  }

  // ----- UTILIDADES -----
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('habit_completions');
      await txn.delete('progress_entries');
      await txn.delete('habits');
      await txn.delete('goals');
    });
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}