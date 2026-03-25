import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/game.dart';

class DatabaseHelper {
  static const _dbName = 'games.db';
  static const _dbVersion = 1;
  static const _tableName = 'games';

  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;
  bool _useMemoryStore = false;
  final List<Game> _memoryGames = [];

  Future<Database> get database async {
    if (_useMemoryStore) {
      throw StateError('Memory store enabled');
    }
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(path, version: _dbVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        platform TEXT NOT NULL,
        status TEXT NOT NULL,
        rating REAL NOT NULL,
        genre TEXT,
        imageUrl TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertGame(Game game) async {
    if (_useMemoryStore) {
      final nextId = (_memoryGames.isEmpty ? 0 : _memoryGames.map((item) => item.id ?? 0).reduce((a, b) => a > b ? a : b)) + 1;
      _memoryGames.add(game.copyWith(id: game.id ?? nextId));
      return 1;
    }

    try {
      final db = await database;
      final map = game.toMap()..remove('id');
      return db.insert(
        _tableName,
        map,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } on StateError {
      _useMemoryStore = true;
      return insertGame(game);
    }
  }

  Future<List<Game>> getAllGames() async {
    if (_useMemoryStore) {
      final games = List<Game>.from(_memoryGames);
      games.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return games;
    }

    try {
      final db = await database;
      final rows = await db.query(_tableName, orderBy: 'createdAt DESC');
      return rows.map(Game.fromMap).toList();
    } on StateError {
      _useMemoryStore = true;
      return getAllGames();
    }
  }

  Future<Game?> getGameById(int id) async {
    if (_useMemoryStore) {
      for (final game in _memoryGames) {
        if (game.id == id) {
          return game;
        }
      }
      return null;
    }

    try {
      final db = await database;
      final rows = await db.query(
        _tableName,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        return null;
      }
      return Game.fromMap(rows.first);
    } on StateError {
      _useMemoryStore = true;
      return getGameById(id);
    }
  }

  Future<int> updateGame(Game game) async {
    if (_useMemoryStore) {
      final index = _memoryGames.indexWhere((item) => item.id == game.id);
      if (index != -1) {
        _memoryGames[index] = game;
      }
      return 1;
    }

    try {
      final db = await database;
      return db.update(
        _tableName,
        game.toMap(),
        where: 'id = ?',
        whereArgs: [game.id],
      );
    } on StateError {
      _useMemoryStore = true;
      return updateGame(game);
    }
  }

  Future<int> deleteGame(int id) async {
    if (_useMemoryStore) {
      _memoryGames.removeWhere((game) => game.id == id);
      return 1;
    }

    try {
      final db = await database;
      return db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
    } on StateError {
      _useMemoryStore = true;
      return deleteGame(id);
    }
  }

  Future<List<Game>> getGamesByStatus(String status) async {
    if (_useMemoryStore) {
      return _memoryGames.where((game) => game.status == status).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    try {
      final db = await database;
      final rows = await db.query(
        _tableName,
        where: 'status = ?',
        whereArgs: [status],
        orderBy: 'createdAt DESC',
      );
      return rows.map(Game.fromMap).toList();
    } on StateError {
      _useMemoryStore = true;
      return getGamesByStatus(status);
    }
  }

  Future<List<Game>> getGamesByPlatform(String platform) async {
    if (_useMemoryStore) {
      return _memoryGames.where((game) => game.platform == platform).toList()
        ..sort((a, b) => a.title.compareTo(b.title));
    }

    try {
      final db = await database;
      final rows = await db.query(
        _tableName,
        where: 'platform = ?',
        whereArgs: [platform],
        orderBy: 'title ASC',
      );
      return rows.map(Game.fromMap).toList();
    } on StateError {
      _useMemoryStore = true;
      return getGamesByPlatform(platform);
    }
  }

  Future<List<Game>> getGamesByRating(double rating) async {
    if (_useMemoryStore) {
      return _memoryGames.where((game) => game.rating == rating).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    try {
      final db = await database;
      final rows = await db.query(
        _tableName,
        where: 'rating = ?',
        whereArgs: [rating],
        orderBy: 'createdAt DESC',
      );
      return rows.map(Game.fromMap).toList();
    } on StateError {
      _useMemoryStore = true;
      return getGamesByRating(rating);
    }
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
    }
  }
}