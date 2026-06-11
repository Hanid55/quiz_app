import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user_model.dart';
import '../models/quiz_model.dart';
import '../models/question_model.dart';
import '../models/result_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'quiz_app.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('admin', 'student')),
        created_at TEXT NOT NULL
      )
    ''');

    // Quizzes table
    await db.execute('''
      CREATE TABLE quizzes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        time_limit_minutes INTEGER NOT NULL DEFAULT 10,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_by INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (created_by) REFERENCES users(id)
      )
    ''');

    // Questions table
    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quiz_id INTEGER NOT NULL,
        question_text TEXT NOT NULL,
        option_a TEXT NOT NULL,
        option_b TEXT NOT NULL,
        option_c TEXT NOT NULL,
        option_d TEXT NOT NULL,
        correct_option TEXT NOT NULL CHECK(correct_option IN ('A','B','C','D')),
        marks INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE
      )
    ''');

    // Results table
    await db.execute('''
      CREATE TABLE results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        quiz_id INTEGER NOT NULL,
        score INTEGER NOT NULL,
        total_marks INTEGER NOT NULL,
        time_taken_seconds INTEGER NOT NULL,
        attempted_at TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES users(id),
        FOREIGN KEY (quiz_id) REFERENCES quizzes(id)
      )
    ''');

    // Answers table (stores each answer for review)
    await db.execute('''
      CREATE TABLE answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        result_id INTEGER NOT NULL,
        question_id INTEGER NOT NULL,
        selected_option TEXT,
        is_correct INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (result_id) REFERENCES results(id) ON DELETE CASCADE,
        FOREIGN KEY (question_id) REFERENCES questions(id)
      )
    ''');

    // Session table (replaces shared_preferences)
    await db.execute('''
      CREATE TABLE session (
        id INTEGER PRIMARY KEY,
        user_id INTEGER NOT NULL
      )
    ''');

    // Seed default admin account
    await db.insert('users', {
      'name': 'Administrator',
      'username': 'admin',
      'password': 'admin123',
      'role': 'admin',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ─── SESSION OPERATIONS ───────────────────────────────────────────

  Future<void> setActiveSession(int userId) async {
    final db = await database;
    await db.delete('session');
    await db.insert('session', {'id': 1, 'user_id': userId});
  }

  Future<UserModel?> getActiveSession() async {
    final db = await database;
    final session = await db.query('session', limit: 1);
    if (session.isEmpty) return null;
    final userId = session.first['user_id'] as int;
    final users = await db.query('users', where: 'id = ?', whereArgs: [userId]);
    if (users.isEmpty) return null;
    return UserModel.fromMap(users.first);
  }

  Future<void> clearActiveSession() async {
    final db = await database;
    await db.delete('session');
  }

  // ─── USER OPERATIONS ──────────────────────────────────────────────

  Future<UserModel?> login(String username, String password) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  Future<int> registerStudent(UserModel user) async {
    final db = await database;
    return await db.insert('users', user.toMap());
  }

  Future<List<UserModel>> getAllStudents() async {
    final db = await database;
    final result = await db.query('users', where: 'role = ?', whereArgs: ['student']);
    return result.map((e) => UserModel.fromMap(e)).toList();
  }

  Future<bool> usernameExists(String username) async {
    final db = await database;
    final result = await db.query('users', where: 'username = ?', whereArgs: [username]);
    return result.isNotEmpty;
  }

  // ─── QUIZ OPERATIONS ──────────────────────────────────────────────

  Future<int> createQuiz(QuizModel quiz) async {
    final db = await database;
    return await db.insert('quizzes', quiz.toMap());
  }

  Future<int> updateQuiz(QuizModel quiz) async {
    final db = await database;
    return await db.update('quizzes', quiz.toMap(), where: 'id = ?', whereArgs: [quiz.id]);
  }

  Future<int> deleteQuiz(int quizId) async {
    final db = await database;
    // Also delete questions and results via CASCADE
    await db.delete('results', where: 'quiz_id = ?', whereArgs: [quizId]);
    await db.delete('questions', where: 'quiz_id = ?', whereArgs: [quizId]);
    return await db.delete('quizzes', where: 'id = ?', whereArgs: [quizId]);
  }

  Future<List<QuizModel>> getAllQuizzes() async {
    final db = await database;
    final result = await db.query('quizzes', orderBy: 'created_at DESC');
    return result.map((e) => QuizModel.fromMap(e)).toList();
  }

  Future<List<QuizModel>> getActiveQuizzes() async {
    final db = await database;
    final result = await db.query('quizzes',
        where: 'is_active = ?', whereArgs: [1], orderBy: 'created_at DESC');
    return result.map((e) => QuizModel.fromMap(e)).toList();
  }

  Future<int> toggleQuizStatus(int quizId, bool isActive) async {
    final db = await database;
    return await db.update(
      'quizzes',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [quizId],
    );
  }

  // ─── QUESTION OPERATIONS ──────────────────────────────────────────

  Future<int> addQuestion(QuestionModel question) async {
    final db = await database;
    return await db.insert('questions', question.toMap());
  }

  Future<int> updateQuestion(QuestionModel question) async {
    final db = await database;
    return await db.update('questions', question.toMap(),
        where: 'id = ?', whereArgs: [question.id]);
  }

  Future<int> deleteQuestion(int questionId) async {
    final db = await database;
    return await db.delete('questions', where: 'id = ?', whereArgs: [questionId]);
  }

  Future<List<QuestionModel>> getQuizQuestions(int quizId) async {
    final db = await database;
    final result =
    await db.query('questions', where: 'quiz_id = ?', whereArgs: [quizId]);
    return result.map((e) => QuestionModel.fromMap(e)).toList();
  }

  // ─── RESULT OPERATIONS ────────────────────────────────────────────

  Future<int> saveResult(ResultModel result, List<Map<String, dynamic>> answers) async {
    final db = await database;
    final resultId = await db.insert('results', result.toMap());

    for (final answer in answers) {
      await db.insert('answers', {
        'result_id': resultId,
        'question_id': answer['question_id'],
        'selected_option': answer['selected_option'],
        'is_correct': answer['is_correct'] ? 1 : 0,
      });
    }
    return resultId;
  }

  Future<bool> hasStudentAttempted(int studentId, int quizId) async {
    final db = await database;
    final result = await db.query('results',
        where: 'student_id = ? AND quiz_id = ?', whereArgs: [studentId, quizId]);
    return result.isNotEmpty;
  }

  Future<List<ResultModel>> getStudentResults(int studentId) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT r.*, q.title as quiz_title
      FROM results r
      JOIN quizzes q ON r.quiz_id = q.id
      WHERE r.student_id = ?
      ORDER BY r.attempted_at DESC
    ''', [studentId]);
    return result.map((e) => ResultModel.fromMap(e)).toList();
  }

  Future<List<ResultModel>> getQuizResults(int quizId) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT r.*, u.name as student_name, q.title as quiz_title
      FROM results r
      JOIN users u ON r.student_id = u.id
      JOIN quizzes q ON r.quiz_id = q.id
      WHERE r.quiz_id = ?
      ORDER BY r.score DESC
    ''', [quizId]);
    return result.map((e) => ResultModel.fromMap(e)).toList();
  }

  Future<List<Map<String, dynamic>>> getResultAnswers(int resultId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT a.*, q.question_text, q.option_a, q.option_b, q.option_c, q.option_d, q.correct_option
      FROM answers a
      JOIN questions q ON a.question_id = q.id
      WHERE a.result_id = ?
    ''', [resultId]);
  }
}