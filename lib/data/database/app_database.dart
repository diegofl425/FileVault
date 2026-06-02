import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

/// Base de datos local SQLite para FileVault
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'filevault.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // ─── Índice de archivos ────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE file_index (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        path TEXT NOT NULL UNIQUE,
        extension TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'other',
        size INTEGER NOT NULL DEFAULT 0,
        modified_at INTEGER NOT NULL DEFAULT 0,
        is_directory INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_file_name ON file_index(name)');
    await db.execute(
        'CREATE INDEX idx_file_category ON file_index(category)');
    await db.execute(
        'CREATE INDEX idx_file_extension ON file_index(extension)');

    // ─── Archivos recientes ───────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE recent_files (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        path TEXT NOT NULL UNIQUE,
        extension TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'other',
        size INTEGER NOT NULL DEFAULT 0,
        accessed_at INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // ─── Carpetas favoritas ───────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE favorites (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        path TEXT NOT NULL UNIQUE,
        sort_order INTEGER NOT NULL DEFAULT 0,
        added_at INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // ─── Historial de búsquedas ───────────────────────────────────────────
    await db.execute('''
      CREATE TABLE search_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        query TEXT NOT NULL UNIQUE,
        searched_at INTEGER NOT NULL DEFAULT 0
      )
    ''');


  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Índice de archivos
  // ═══════════════════════════════════════════════════════════════════════════

  /// Inserta o actualiza un archivo en el índice
  Future<void> upsertFileIndex({
    required String name,
    required String path,
    required String extension,
    required String category,
    required int size,
    required int modifiedAt,
    required bool isDirectory,
  }) async {
    final db = await database;
    await db.insert(
      'file_index',
      {
        'name': name,
        'path': path,
        'extension': extension,
        'category': category,
        'size': size,
        'modified_at': modifiedAt,
        'is_directory': isDirectory ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
  /// Inserta un lote de archivos en el índice
  Future<void> insertFileIndexBatch(List<Map<String, dynamic>> files) async {
    final db = await database;
    final batch = db.batch();
    for (final file in files) {
      batch.insert(
        'file_index',
        file,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Busca archivos por nombre en el índice
  Future<List<Map<String, dynamic>>> searchFileIndex(
    String query, {
    String? category,
    int limit = 200,
  }) async {
    final db = await database;
    final where = StringBuffer('name LIKE ?');
    final args = <dynamic>['%$query%'];

    if (category != null) {
      where.write(' AND category = ?');
      args.add(category);
    }

    return db.query(
      'file_index',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'modified_at DESC',
      limit: limit,
    );
  }

  /// Limpia y reconstruye el índice
  Future<void> clearFileIndex() async {
    final db = await database;
    await db.delete('file_index');
  }

  /// Obtiene estadísticas de archivos por categoría (conteo y tamaño en bytes)
  Future<Map<String, Map<String, int>>> getFileStatsByCategory() async {
    final db = await database;
    final results = await db.rawQuery(
      'SELECT category, COUNT(*) as count, SUM(size) as total_size FROM file_index GROUP BY category',
    );
    return {
      for (final row in results)
        row['category'] as String: {
          'count': row['count'] as int,
          'size': (row['total_size'] as int?) ?? 0,
        },
    };
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Archivos recientes
  // ═══════════════════════════════════════════════════════════════════════════

  /// Registra un archivo como accedido recientemente
  Future<void> addRecentFile({
    required String name,
    required String path,
    required String extension,
    required String category,
    required int size,
  }) async {
    final db = await database;
    await db.insert(
      'recent_files',
      {
        'name': name,
        'path': path,
        'extension': extension,
        'category': category,
        'size': size,
        'accessed_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Mantener solo los últimos 50
    await db.execute('''
      DELETE FROM recent_files WHERE id NOT IN (
        SELECT id FROM recent_files ORDER BY accessed_at DESC LIMIT 50
      )
    ''');
  }

  /// Obtiene los archivos recientes
  Future<List<Map<String, dynamic>>> getRecentFiles({int limit = 50}) async {
    final db = await database;
    return db.query(
      'recent_files',
      orderBy: 'accessed_at DESC',
      limit: limit,
    );
  }

  /// Limpia archivos recientes
  Future<void> clearRecentFiles() async {
    final db = await database;
    await db.delete('recent_files');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Carpetas favoritas
  // ═══════════════════════════════════════════════════════════════════════════

  /// Agrega una carpeta a favoritos
  Future<void> addFavorite({
    required String name,
    required String path,
  }) async {
    final db = await database;
    final count = await db.rawQuery('SELECT MAX(sort_order) as m FROM favorites');
    final maxOrder = (count.first['m'] as int?) ?? 0;

    await db.insert(
      'favorites',
      {
        'name': name,
        'path': path,
        'sort_order': maxOrder + 1,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Elimina una carpeta de favoritos
  Future<void> removeFavorite(String path) async {
    final db = await database;
    await db.delete('favorites', where: 'path = ?', whereArgs: [path]);
  }

  /// Verifica si una carpeta es favorita
  Future<bool> isFavorite(String path) async {
    final db = await database;
    final result = await db.query(
      'favorites',
      where: 'path = ?',
      whereArgs: [path],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  /// Obtiene todas las carpetas favoritas
  Future<List<Map<String, dynamic>>> getFavorites() async {
    final db = await database;
    return db.query('favorites', orderBy: 'sort_order ASC');
  }

  /// Reordena favoritos
  Future<void> reorderFavorites(List<String> paths) async {
    final db = await database;
    final batch = db.batch();
    for (int i = 0; i < paths.length; i++) {
      batch.update(
        'favorites',
        {'sort_order': i},
        where: 'path = ?',
        whereArgs: [paths[i]],
      );
    }
    await batch.commit(noResult: true);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Historial de búsquedas
  // ═══════════════════════════════════════════════════════════════════════════

  /// Agrega una consulta al historial
  Future<void> addSearchHistory(String query) async {
    final db = await database;
    await db.insert(
      'search_history',
      {
        'query': query,
        'searched_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Mantener solo las últimas 20
    await db.execute('''
      DELETE FROM search_history WHERE id NOT IN (
        SELECT id FROM search_history ORDER BY searched_at DESC LIMIT 20
      )
    ''');
  }

  /// Obtiene el historial de búsquedas
  Future<List<String>> getSearchHistory() async {
    final db = await database;
    final results = await db.query(
      'search_history',
      orderBy: 'searched_at DESC',
      limit: 20,
    );
    return results.map((r) => r['query'] as String).toList();
  }

  /// Elimina una entrada del historial
  Future<void> deleteSearchHistoryEntry(String query) async {
    final db = await database;
    await db.delete('search_history', where: 'query = ?', whereArgs: [query]);
  }

  /// Limpia todo el historial
  Future<void> clearSearchHistory() async {
    final db = await database;
    await db.delete('search_history');
  }



  /// Cierra la base de datos
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
