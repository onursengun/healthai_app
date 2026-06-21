import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class DatabaseHelper {
  static const _databaseName = "healthai_mobile.db";
  static const _databaseVersion = 1;

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, _databaseName);
    return await openDatabase(path, version: _databaseVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE Users (
        UserID INTEGER PRIMARY KEY AUTOINCREMENT,
        AdSoyad TEXT,
        Email TEXT UNIQUE,
        Sifre TEXT,
        is_synced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE analysis_history (
        ID INTEGER PRIMARY KEY AUTOINCREMENT,
        UserID INTEGER,
        Modul TEXT,
        ModulName TEXT,
        RiskSkoru INTEGER,
        SonucDurumu TEXT,
        Tarih TEXT,
        Slug TEXT,
        GirdiVerisi TEXT,
        is_synced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE diet_history (
        ID INTEGER PRIMARY KEY AUTOINCREMENT,
        UserID INTEGER,
        GirdiVerisi TEXT,
        SonucDurumu TEXT,
        RiskSkoru INTEGER,
        Tarih TEXT,
        is_synced INTEGER DEFAULT 0
      )
    ''');
  }

  Future<Map<String, dynamic>?> loginUser(String email, String password) async {
    Database db = await instance.database;
    List<Map<String, dynamic>> res = await db.query(
      'Users',
      where: 'Email = ? AND Sifre = ?',
      whereArgs: [email, password],
    );
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> registerUser(String name, String email, String password) async {
    Database db = await instance.database;
    return await db.insert('Users', {
      'AdSoyad': name,
      'Email': email,
      'Sifre': password,
      'is_synced': 0
    });
  }

  Future<int> insert(String table, Map<String, dynamic> row) async {
    Database db = await instance.database;
    return await db.insert(table, row);
  }

  Future<List<Map<String, dynamic>>> queryAllRows(String table) async {
    Database db = await instance.database;
    return await db.query(table);
  }

  Future<List<Map<String, dynamic>>> queryUnsyncedRecords(String table) async {
    Database db = await instance.database;
    return await db.query(table, where: 'is_synced = ?', whereArgs: [0]);
  }

  Future<int> markAsSynced(String table, int id) async {
    Database db = await instance.database;
    return await db.update(table, {'is_synced': 1}, where: 'ID = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, int id) async {
    final db = await instance.database;
    return await db.delete(table, where: 'ID = ?', whereArgs: [id]);
  }

  Future<int> deleteAnalysis(int id) async {
    final db = await instance.database;
    return await db.delete('analysis_history', where: 'ID = ?', whereArgs: [id]);
  }

  Future<int> clearAllAnalyses() async {
    final db = await instance.database;
    return await db.delete('analysis_history', where: 'Slug != ?', whereArgs: ['diet']);
  }
}