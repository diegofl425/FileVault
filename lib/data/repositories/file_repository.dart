import '../../domain/entities/file_item.dart';
import '../../domain/entities/storage_info.dart';
import '../services/file_system_service.dart';

/// Repositorio de archivos - capa intermedia entre servicios y BLoC
class FileRepository {
  FileRepository({FileSystemService? fileSystemService})
      : _fileSystemService = fileSystemService ?? FileSystemService();

  final FileSystemService _fileSystemService;

  /// Lista los archivos de un directorio aplicando ordenamiento
  Future<List<FileItem>> getFiles({
    required String path,
    bool showHidden = false,
    SortCriteria sortBy = SortCriteria.name,
    SortDirection sortDirection = SortDirection.ascending,
  }) async {
    final files = await _fileSystemService.listDirectory(
      path: path,
      showHidden: showHidden,
    );

    return _sortFiles(files, sortBy, sortDirection);
  }

  /// Obtiene información del almacenamiento
  Future<StorageInfo> getStorageInfo() =>
      _fileSystemService.getStorageInfo();

  /// Obtiene archivos recientes
  Future<List<FileItem>> getRecentFiles({int limit = 20}) =>
      _fileSystemService.getRecentFiles(limit: limit);

  /// Crea una carpeta nueva
  Future<bool> createDirectory(String path) =>
      _fileSystemService.createDirectory(path);

  /// Renombra un archivo/carpeta
  Future<bool> rename(String oldPath, String newPath) =>
      _fileSystemService.rename(oldPath, newPath);

  /// Elimina un archivo/carpeta
  Future<bool> delete(String path) => _fileSystemService.delete(path);

  /// Copia un archivo
  Future<bool> copyFile(String sourcePath, String destPath) =>
      _fileSystemService.copyFile(sourcePath, destPath);

  /// Mueve un archivo
  Future<bool> moveFile(String sourcePath, String destPath) =>
      _fileSystemService.moveFile(sourcePath, destPath);

  /// Calcula el tamaño de una carpeta
  Future<int> getDirectorySize(String path) =>
      _fileSystemService.calculateDirectorySize(path);

  // ─── Ordenamiento ──────────────────────────────────────────────────────
  List<FileItem> _sortFiles(
    List<FileItem> files,
    SortCriteria sortBy,
    SortDirection sortDirection,
  ) {
    // Primero separar carpetas y archivos
    final dirs = files.where((f) => f.isDirectory).toList();
    final items = files.where((f) => !f.isDirectory).toList();

    final comparator = _buildComparator(sortBy);

    dirs.sort(comparator);
    items.sort(comparator);

    if (sortDirection == SortDirection.descending) {
      dirs.sort((a, b) => comparator(b, a));
      items.sort((a, b) => comparator(b, a));
    }

    // Carpetas siempre primero
    return [...dirs, ...items];
  }

  int Function(FileItem, FileItem) _buildComparator(SortCriteria sortBy) {
    return switch (sortBy) {
      SortCriteria.name => (a, b) =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      SortCriteria.date => (a, b) =>
          b.modifiedAt.compareTo(a.modifiedAt),
      SortCriteria.size => (a, b) => b.size.compareTo(a.size),
      SortCriteria.type => (a, b) =>
          a.extension.compareTo(b.extension),
    };
  }
}
