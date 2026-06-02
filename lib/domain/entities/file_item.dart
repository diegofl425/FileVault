import 'package:equatable/equatable.dart';
import '../../core/utils/mime_utils.dart';

/// Entidad principal que representa un archivo o carpeta
class FileItem extends Equatable {
  const FileItem({
    required this.name,
    required this.path,
    required this.isDirectory,
    required this.size,
    required this.modifiedAt,
    this.createdAt,
    this.extension = '',
    this.mimeType,
    this.isFavorite = false,
    this.isHidden = false,
  });

  final String name;
  final String path;
  final bool isDirectory;
  final int size; // bytes
  final DateTime modifiedAt;
  final DateTime? createdAt;
  final String extension;
  final String? mimeType;
  final bool isFavorite;
  final bool isHidden;

  /// Categoría del archivo basada en su extensión
  FileCategory get category {
    if (isDirectory) return FileCategory.folder;
    return MimeUtils.categoryFromExtension(extension);
  }

  /// Nombre sin extensión
  String get nameWithoutExtension {
    if (isDirectory || extension.isEmpty) return name;
    return name.endsWith('.$extension')
        ? name.substring(0, name.length - extension.length - 1)
        : name;
  }

  FileItem copyWith({
    String? name,
    String? path,
    bool? isDirectory,
    int? size,
    DateTime? modifiedAt,
    DateTime? createdAt,
    String? extension,
    String? mimeType,
    bool? isFavorite,
    bool? isHidden,
  }) {
    return FileItem(
      name: name ?? this.name,
      path: path ?? this.path,
      isDirectory: isDirectory ?? this.isDirectory,
      size: size ?? this.size,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      createdAt: createdAt ?? this.createdAt,
      extension: extension ?? this.extension,
      mimeType: mimeType ?? this.mimeType,
      isFavorite: isFavorite ?? this.isFavorite,
      isHidden: isHidden ?? this.isHidden,
    );
  }

  @override
  List<Object?> get props => [path, name, modifiedAt];
}

/// Criterio de ordenamiento de archivos
enum SortCriteria { name, date, size, type }

/// Dirección de ordenamiento
enum SortDirection { ascending, descending }
