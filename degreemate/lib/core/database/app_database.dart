import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../app/config/app_config.dart';
import 'seed_data.dart';

class AppDatabase {
  AppDatabase._([this._factory, this._customPath]);

  static final AppDatabase instance = AppDatabase._();

  factory AppDatabase.forTesting({
    required DatabaseFactory factory,
    String? path,
  }) {
    return AppDatabase._(factory, path ?? inMemoryDatabasePath);
  }

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbFactory = _factory ?? databaseFactory;
    final String path;
    if (_customPath != null) {
      path = _customPath;
    } else {
      final dbPath = await getDatabasesPath();
      path = p.join(dbPath, AppConfig.databaseName);
    }

    return dbFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: AppConfig.databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        roll_number TEXT NOT NULL,
        course_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        password_hash TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE courses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_code TEXT NOT NULL UNIQUE,
        course_name TEXT NOT NULL,
        description TEXT NOT NULL,
        duration_years INTEGER NOT NULL,
        total_semesters INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE semesters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        semester_number INTEGER NOT NULL,
        semester_name TEXT NOT NULL,
        description TEXT NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        subject_code TEXT NOT NULL,
        subject_name TEXT NOT NULL,
        credits INTEGER NOT NULL,
        description TEXT NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE study_materials (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        material_type TEXT NOT NULL,
        content_summary TEXT NOT NULL,
        file_size_bytes INTEGER NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE question_papers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        exam_year INTEGER NOT NULL,
        exam_session TEXT NOT NULL,
        university_name TEXT NOT NULL,
        sample_questions TEXT NOT NULL,
        answer_key_summary TEXT NOT NULL,
        file_size_bytes INTEGER NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE important_qa (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        unit_name TEXT NOT NULL,
        question TEXT NOT NULL,
        answer TEXT NOT NULL,
        marks_weightage INTEGER NOT NULL,
        difficulty TEXT NOT NULL,
        is_frequently_asked INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quizzes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL,
        total_marks INTEGER NOT NULL,
        passing_marks INTEGER NOT NULL,
        difficulty TEXT NOT NULL,
        FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quiz_id INTEGER NOT NULL,
        question_text TEXT NOT NULL,
        option_a TEXT NOT NULL,
        option_b TEXT NOT NULL,
        option_c TEXT NOT NULL,
        option_d TEXT NOT NULL,
        correct_option TEXT NOT NULL,
        explanation TEXT NOT NULL,
        marks INTEGER NOT NULL,
        question_order INTEGER NOT NULL,
        FOREIGN KEY (quiz_id) REFERENCES quizzes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quiz_id INTEGER NOT NULL,
        quiz_title TEXT NOT NULL,
        total_questions INTEGER NOT NULL,
        correct_answers INTEGER NOT NULL,
        wrong_answers INTEGER NOT NULL,
        score INTEGER NOT NULL,
        total_marks INTEGER NOT NULL,
        percentage REAL NOT NULL,
        time_taken_seconds INTEGER NOT NULL,
        status TEXT NOT NULL,
        answers_json TEXT NOT NULL,
        attempted_at TEXT NOT NULL,
        FOREIGN KEY (quiz_id) REFERENCES quizzes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_type TEXT NOT NULL,
        item_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        created_at TEXT NOT NULL,
        UNIQUE(item_type, item_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE downloads (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_type TEXT NOT NULL,
        item_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        local_path TEXT NOT NULL,
        file_size_bytes INTEGER NOT NULL,
        downloaded_at TEXT NOT NULL,
        UNIQUE(item_type, item_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE personal_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        tags TEXT NOT NULL,
        category TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        notification_type TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_sem_course ON semesters(course_id)');
    await db.execute('CREATE INDEX idx_sub_sem ON subjects(course_id, semester_id)');
    await db.execute('CREATE INDEX idx_mat_sub ON study_materials(course_id, semester_id, subject_id)');
    await db.execute('CREATE INDEX idx_qp_sub ON question_papers(course_id, semester_id, subject_id)');
    await db.execute('CREATE INDEX idx_notes_pin ON personal_notes(is_pinned, updated_at)');

    await seedDatabase(db);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

