import 'package:intl/intl.dart';

/// Utilidades para formateo de tamaños de archivo
class FileSizeUtils {
  FileSizeUtils._();

  /// Formatea bytes a formato legible (KB, MB, GB)
  static String format(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Formatea bytes con bytes exactos también
  static String formatDetailed(int bytes) {
    final readable = format(bytes);
    final formatter = NumberFormat('#,###');
    return '$readable (${formatter.format(bytes)} bytes)';
  }
}

/// Utilidades para fechas relativas (evitamos conflicto con DateUtils de Flutter)
class FileDateUtils {
  FileDateUtils._();

  /// Formatea fecha como tiempo relativo
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Justo ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    if (diff.inDays < 30) {
      final weeks = (diff.inDays / 7).floor();
      return weeks == 1 ? 'Hace 1 semana' : 'Hace $weeks semanas';
    }
    return DateFormat('d MMM yyyy').format(date);
  }

  /// Formatea fecha completa
  static String formatFull(DateTime date) {
    return DateFormat('d MMMM yyyy, HH:mm').format(date);
  }

  /// Formatea solo la fecha
  static String formatDate(DateTime date) {
    return DateFormat('d MMM yyyy').format(date);
  }
}
