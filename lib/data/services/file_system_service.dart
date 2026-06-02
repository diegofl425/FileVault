import 'dart:io';
import 'package:path/path.dart' as p;
import '../../domain/entities/file_item.dart';
import '../../domain/entities/storage_info.dart';
import '../../core/utils/mime_utils.dart';

/// Servicio para interactuar con el sistema de archivos del dispositivo
class FileSystemService {
  /// Ruta raíz del almacenamiento interno
  static const String internalStoragePath = '/storage/emulated/0';

  /// Obtiene la lista de archivos de un directorio
  Future<List<FileItem>> listDirectory({
    required String path,
    bool showHidden = false,
  }) async {
    final dir = Directory(path);
    if (!dir.existsSync()) return [];

    final items = <FileItem>[];

    try {
      final entities = dir.listSync(followLinks: false);

      for (final entity in entities) {
        final name = p.basename(entity.path);

        // Filtrar archivos ocultos si es necesario
        if (!showHidden && name.startsWith('.')) continue;

        final isDir = entity is Directory;
        final ext = isDir ? '' : p.extension(name).replaceAll('.', '');
        final stat = entity.statSync();

        items.add(FileItem(
          name: name,
          path: entity.path,
          isDirectory: isDir,
          size: isDir ? 0 : stat.size,
          modifiedAt: stat.modified,
          createdAt: stat.changed,
          extension: ext,
          mimeType: isDir ? null : _getMimeType(ext),
          isHidden: name.startsWith('.'),
        ));
      }
    } catch (e) {
      // Permisos insuficientes u otro error
      return [];
    }

    return items;
  }

  /// Obtiene información de almacenamiento
  Future<StorageInfo> getStorageInfo() async {
    try {
      // En Android real usaríamos StatFs via MethodChannel
      return const StorageInfo(
        totalBytes: 64 * 1024 * 1024 * 1024, // 64 GB placeholder
        usedBytes: 32 * 1024 * 1024 * 1024,   // 32 GB placeholder
        freeBytes: 32 * 1024 * 1024 * 1024,   // 32 GB placeholder
        imagesBytes: 8 * 1024 * 1024 * 1024,
        videosBytes: 10 * 1024 * 1024 * 1024,
        audioBytes: 2 * 1024 * 1024 * 1024,
        documentsBytes: 1 * 1024 * 1024 * 1024,
        otherBytes: 11 * 1024 * 1024 * 1024,
      );
    } catch (_) {
      return StorageInfo.empty;
    }
  }

  /// Obtiene los archivos recientes (modificados recientemente)
  Future<List<FileItem>> getRecentFiles({int limit = 20}) async {
    // En producción esto usaría la base de datos local
    return [];
  }

  /// Crea una carpeta nueva
  Future<bool> createDirectory(String path) async {
    try {
      await Directory(path).create(recursive: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Renombra un archivo o carpeta
  Future<bool> rename(String oldPath, String newPath) async {
    try {
      final entity = FileSystemEntity.typeSync(oldPath);
      if (entity == FileSystemEntityType.file) {
        await File(oldPath).rename(newPath);
      } else {
        await Directory(oldPath).rename(newPath);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Elimina un archivo o carpeta
  Future<bool> delete(String path) async {
    try {
      final entity = FileSystemEntity.typeSync(path);
      if (entity == FileSystemEntityType.file) {
        await File(path).delete();
      } else {
        await Directory(path).delete(recursive: true);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Copia un archivo a un destino
  Future<bool> copyFile(String sourcePath, String destPath) async {
    try {
      await File(sourcePath).copy(destPath);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Mueve un archivo a un destino
  Future<bool> moveFile(String sourcePath, String destPath) async {
    try {
      await File(sourcePath).rename(destPath);
      return true;
    } catch (_) {
      // Intentar copiar + eliminar si rename falla
      // (diferentes filesystems)
      final copied = await copyFile(sourcePath, destPath);
      if (copied) {
        return delete(sourcePath);
      }
      return false;
    }
  }

  /// Verifica si un archivo/carpeta existe
  bool exists(String path) {
    return File(path).existsSync() || Directory(path).existsSync();
  }

  /// Calcula el tamaño total de una carpeta
  Future<int> calculateDirectorySize(String path) async {
    int totalSize = 0;
    try {
      final dir = Directory(path);
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }
    } catch (_) {}
    return totalSize;
  }

  String? _getMimeType(String extension) {
    final category = MimeUtils.categoryFromExtension(extension);
    return switch (category) {
      FileCategory.image => 'image/${extension.toLowerCase()}',
      FileCategory.video => 'video/${extension.toLowerCase()}',
      FileCategory.audio => 'audio/${extension.toLowerCase()}',
      FileCategory.document => 'application/${extension.toLowerCase()}',
      _ => null,
    };
  }

  /// Ruta de la carpeta de descargas
  Future<String> getDownloadsPath() async {
    return '$internalStoragePath/Download';
  }

  /// Ruta de la carpeta de imágenes (DCIM)
  String getDcimPath() => '$internalStoragePath/DCIM';

  /// Ruta de la carpeta de documentos
  String getDocumentsPath() => '$internalStoragePath/Documents';

  /// Ruta de la carpeta de imágenes
  String getPicturesPath() => '$internalStoragePath/Pictures';
}
