import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/song.dart';

class DatabaseHelper {
  static const String _databaseName = 'music_app.db';
  static const int _databaseVersion = 1;
  
  static const String tableFavorites = 'favorites';
  static const String columnId = '_id';
  static const String columnPath = 'path';
  static const String columnFileName = 'file_name';
  static const String columnTitle = 'title';
  static const String columnArtist = 'artist';
  static const String columnAlbum = 'album';
  static const String columnCoverUrl = 'cover_url';
  static const String columnDuration = 'duration';
  static const String columnFileSize = 'file_size';
  static const String columnDateAdded = 'date_added';
  
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  DatabaseHelper._init();
  
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }
  
  Future<Database> _initDatabase() async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    
    final documentsDirectory = await getDatabasesPath();
    final path = join(documentsDirectory, _databaseName);
    
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }
  
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableFavorites (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnPath TEXT UNIQUE NOT NULL,
        $columnFileName TEXT NOT NULL,
        $columnTitle TEXT,
        $columnArtist TEXT,
        $columnAlbum TEXT,
        $columnCoverUrl TEXT,
        $columnDuration INTEGER,
        $columnFileSize INTEGER,
        $columnDateAdded INTEGER NOT NULL
      )
    ''');
    
    await db.execute('''
      CREATE INDEX idx_path ON $tableFavorites($columnPath)
    ''');
    
    await db.execute('''
      CREATE INDEX idx_artist ON $tableFavorites($columnArtist)
    ''');
  }
  
  Future<int> addFavorite(Song song) async {
    final db = await instance.database;
    final songMap = songToMap(song);
    songMap[columnDateAdded] = DateTime.now().millisecondsSinceEpoch;
    
    try {
      return await db.insert(tableFavorites, songMap);
    } catch (e) {
      return await db.update(
        tableFavorites,
        songMap,
        where: '$columnPath = ?',
        whereArgs: [song.path],
      );
    }
  }
  
  Future<int> removeFavorite(String path) async {
    final db = await instance.database;
    return await db.delete(
      tableFavorites,
      where: '$columnPath = ?',
      whereArgs: [path],
    );
  }
  
  Future<bool> isFavorite(String path) async {
    final db = await instance.database;
    final result = await db.query(
      tableFavorites,
      where: '$columnPath = ?',
      whereArgs: [path],
    );
    return result.isNotEmpty;
  }
  
  Future<List<Song>> getAllFavorites() async {
    final db = await instance.database;
    final result = await db.query(
      tableFavorites,
      orderBy: '$columnDateAdded DESC',
    );
    
    return result.map((map) => songFromMap(map)).toList();
  }
  
  Future<List<Song>> searchFavorites(String query) async {
    final db = await instance.database;
    final searchQuery = '%${query.toLowerCase()}%';
    
    final result = await db.query(
      tableFavorites,
      where: '''
        LOWER($columnTitle) LIKE ? OR 
        LOWER($columnArtist) LIKE ? OR 
        LOWER($columnAlbum) LIKE ?
      ''',
      whereArgs: [searchQuery, searchQuery, searchQuery],
      orderBy: '$columnDateAdded DESC',
    );
    
    return result.map((map) => songFromMap(map)).toList();
  }
  
  Future<int> getFavoritesCount() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM $tableFavorites');
    return Sqflite.firstIntValue(result) ?? 0;
  }
  
  Map<String, dynamic> songToMap(Song song) {
    return {
      columnPath: song.path,
      columnFileName: song.fileName,
      columnTitle: song.title,
      columnArtist: song.artist,
      columnAlbum: song.album,
      columnCoverUrl: song.coverUrl,
      columnDuration: song.duration,
      columnFileSize: song.fileSize,
    };
  }
  
  Song songFromMap(Map<String, dynamic> map) {
    return Song(
      path: map[columnPath],
      fileName: map[columnFileName],
      title: map[columnTitle],
      artist: map[columnArtist],
      album: map[columnAlbum],
      coverUrl: map[columnCoverUrl],
      duration: map[columnDuration],
      fileSize: map[columnFileSize],
    );
  }
  
  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
