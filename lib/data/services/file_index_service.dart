import 'dart:io';
import 'dart:isolate';
import '../database/app_database.dart';

/// Servicio que indexa archivos del dispositivo en segundo plano
class FileIndexService {
  FileIndexService._();
  static final FileIndexService instance = FileIndexService._();

  bool _isIndexing = false;
  bool get isIndexing => _isIndexing;

  static const _roots = ['/storage/emulated/0'];

  /// Construye o actualiza el índice de archivos
  Future<void> buildIndex({bool forceRebuild = false}) async {
    if (_isIndexing) return;
    _isIndexing = true;

    try {
      final db = AppDatabase.instance;
      if (forceRebuild) await db.clearFileIndex();

      for (final root in _roots) {
        final files = await Isolate.run(() => _walkFilesystem(root));
        
        // Insert in batches of 500
        const batchSize = 500;
        for (var i = 0; i < files.length; i += batchSize) {
          final end = (i + batchSize < files.length) ? i + batchSize : files.length;
          final batch = files.sublist(i, end);
          await db.insertFileIndexBatch(batch);
        }
      }
    } finally {
      _isIndexing = false;
    }
  }
  /// Busca en el índice (rápido, desde base de datos)
  Future<List<IndexedFile>> searchIndex(
    String query, {
    String? category,
    int limit = 200,
  }) async {
    final db = AppDatabase.instance;
    final rows = await db.searchFileIndex(
      query,
      category: category,
      limit: limit,
    );
    return rows.map(_rowToIndexedFile).toList();
  }

  IndexedFile _rowToIndexedFile(Map<String, dynamic> row) {
    return IndexedFile(
      name: row['name'] as String,
      path: row['path'] as String,
      extension: row['extension'] as String? ?? '',
      category: row['category'] as String? ?? 'other',
      size: row['size'] as int? ?? 0,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(
        row['modified_at'] as int? ?? 0,
      ),
      isDirectory: (row['is_directory'] as int? ?? 0) == 1,
    );
  }

  /// Obtiene estadísticas del almacenamiento desde el índice (conteo y tamaño)
  Future<Map<String, Map<String, int>>> getStorageStats() async {
    return AppDatabase.instance.getFileStatsByCategory();
  }
}

Future<List<Map<String, dynamic>>> _walkFilesystem(String root) async {
  final files = <Map<String, dynamic>>[];
  final skipDirs = {'data', 'obb', '.thumbnails', '.cache', 'cache', 'lost+found', '.data', '.system'};

  Future<void> walk(String dirPath) async {
    try {
      final dir = Directory(dirPath);
      await for (final entity in dir.list(followLinks: false)) {
        final name = entity.path.split('/').last;
        if (name.startsWith('.')) continue;

        if (entity is Directory) {
          // Skip data/obb inside Android
          if (dirPath.endsWith('/Android') && (name == 'data' || name == 'obb')) {
            continue;
          }
          if (skipDirs.contains(name)) continue;
          await walk(entity.path);
        } else if (entity is File) {
          try {
            final stat = entity.statSync();
            final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
            // Determine category inside the isolate
            final category = _getCategoryFromExtension(ext);

            files.add({
              'name': name,
              'path': entity.path,
              'extension': ext,
              'category': category,
              'size': stat.size,
              'modified_at': stat.modified.millisecondsSinceEpoch,
              'is_directory': 0,
            });
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  await walk(root);
  return files;
}

String _getCategoryFromExtension(String extension) {
  final ext = extension.toLowerCase();
  if (const {'jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'heic', 'svg'}.contains(ext)) return 'image';
  if (const {'mp4', 'mkv', 'avi', 'mov', 'webm', '3gp', 'ts'}.contains(ext)) return 'video';
  if (const {'mp3', 'wav', 'ogg', 'flac', 'aac', 'm4a', 'opus'}.contains(ext)) return 'audio';
  if (const {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv'}.contains(ext)) return 'document';
  if (const {'zip', 'rar', '7z', 'tar', 'gz'}.contains(ext)) return 'archive';
  if (ext == 'apk') return 'apk';
  return 'other';
}

/// Modelo de archivo indexado
class IndexedFile {
  const IndexedFile({
    required this.name,
    required this.path,
    required this.extension,
    required this.category,
    required this.size,
    required this.modifiedAt,
    this.isDirectory = false,
  });

  final String name;
  final String path;
  final String extension;
  final String category;
  final int size;
  final DateTime modifiedAt;
  final bool isDirectory;
}
