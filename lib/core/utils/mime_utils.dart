import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Categorías de archivos
enum FileCategory {
  folder,
  image,
  video,
  audio,
  document,
  archive,
  apk,
  unknown,
}

/// Utilidades para tipos MIME y categorización de archivos
class MimeUtils {
  MimeUtils._();

  /// Extensiones de imágenes
  static const _imageExtensions = {
    'jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp',
    'heic', 'heif', 'svg', 'tiff', 'tif', 'ico',
  };

  /// Extensiones de video
  static const _videoExtensions = {
    'mp4', 'mkv', 'avi', 'mov', 'wmv', 'flv',
    'webm', '3gp', 'ts', 'mpeg', 'mpg', 'm4v',
  };

  /// Extensiones de audio
  static const _audioExtensions = {
    'mp3', 'wav', 'ogg', 'flac', 'aac', 'm4a',
    'wma', 'opus', 'mid', 'midi', 'aiff',
  };

  /// Extensiones de documentos
  static const _documentExtensions = {
    'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt',
    'pptx', 'txt', 'rtf', 'odt', 'ods', 'odp',
    'csv', 'md', 'html', 'htm', 'xml', 'json',
  };

  /// Extensiones de archivos comprimidos
  static const _archiveExtensions = {
    'zip', 'rar', '7z', 'tar', 'gz', 'bz2',
    'xz', 'tgz', 'tbz2', 'z',
  };

  /// Determina la categoría de un archivo por su extensión
  static FileCategory categoryFromExtension(String extension) {
    final ext = extension.toLowerCase().replaceAll('.', '');
    return switch (ext) {
      _ when _imageExtensions.contains(ext) => FileCategory.image,
      _ when _videoExtensions.contains(ext) => FileCategory.video,
      _ when _audioExtensions.contains(ext) => FileCategory.audio,
      _ when _documentExtensions.contains(ext) => FileCategory.document,
      _ when _archiveExtensions.contains(ext) => FileCategory.archive,
      'apk' => FileCategory.apk,
      _ => FileCategory.unknown,
    };
  }

  /// Obtiene el color asociado a una categoría
  static Color colorForCategory(FileCategory category) {
    return switch (category) {
      FileCategory.folder => FileTypeColors.folder,
      FileCategory.image => FileTypeColors.image,
      FileCategory.video => FileTypeColors.video,
      FileCategory.audio => FileTypeColors.audio,
      FileCategory.document => FileTypeColors.document,
      FileCategory.archive => FileTypeColors.archive,
      FileCategory.apk => FileTypeColors.apk,
      FileCategory.unknown => FileTypeColors.unknown,
    };
  }

  /// Obtiene el ícono asociado a una categoría
  static IconData iconForCategory(FileCategory category) {
    return switch (category) {
      FileCategory.folder => Icons.folder_rounded,
      FileCategory.image => Icons.image_rounded,
      FileCategory.video => Icons.video_file_rounded,
      FileCategory.audio => Icons.audio_file_rounded,
      FileCategory.document => Icons.description_rounded,
      FileCategory.archive => Icons.folder_zip_rounded,
      FileCategory.apk => Icons.android_rounded,
      FileCategory.unknown => Icons.insert_drive_file_rounded,
    };
  }

  /// Nombre legible de la categoría
  static String nameForCategory(FileCategory category) {
    return switch (category) {
      FileCategory.folder => 'Carpeta',
      FileCategory.image => 'Imagen',
      FileCategory.video => 'Video',
      FileCategory.audio => 'Audio',
      FileCategory.document => 'Documento',
      FileCategory.archive => 'Archivo ZIP',
      FileCategory.apk => 'Aplicación',
      FileCategory.unknown => 'Archivo',
    };
  }

  /// Verifica si un archivo es una imagen
  static bool isImage(String extension) =>
      _imageExtensions.contains(extension.toLowerCase().replaceAll('.', ''));

  /// Verifica si un archivo es un video
  static bool isVideo(String extension) =>
      _videoExtensions.contains(extension.toLowerCase().replaceAll('.', ''));

  /// Verifica si es un archivo comprimido
  static bool isArchive(String extension) =>
      _archiveExtensions.contains(extension.toLowerCase().replaceAll('.', ''));

  /// Obtiene el tipo MIME basado en la extensión
  static String mimeFromExtension(String extension) {
    final ext = extension.toLowerCase().replaceAll('.', '');
    if (_imageExtensions.contains(ext)) return 'image/$ext';
    if (_videoExtensions.contains(ext)) return 'video/$ext';
    if (_audioExtensions.contains(ext)) return 'audio/$ext';
    if (_documentExtensions.contains(ext)) {
      if (ext == 'pdf') return 'application/pdf';
      if (ext == 'json') return 'application/json';
      return 'text/plain';
    }
    if (_archiveExtensions.contains(ext)) return 'application/zip';
    if (ext == 'apk') return 'application/vnd.android.package-archive';
    return 'application/octet-stream';
  }
}
