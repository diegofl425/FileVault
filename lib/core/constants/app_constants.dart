import 'package:flutter/material.dart';

/// Colores por tipo de archivo (Material Design 3)
class FileTypeColors {
  FileTypeColors._();

  static const Color folder = Color(0xFFFFA000);       // Ámbar
  static const Color image = Color(0xFF43A047);        // Verde
  static const Color video = Color(0xFFE53935);        // Rojo
  static const Color audio = Color(0xFF8E24AA);        // Púrpura
  static const Color document = Color(0xFF1565C0);     // Azul oscuro
  static const Color archive = Color(0xFF6D4C41);      // Café
  static const Color apk = Color(0xFF00897B);          // Teal
  static const Color unknown = Color(0xFF546E7A);      // Gris azulado

  // Colores de categoría para el StorageBar
  static const Color storageImages = Color(0xFF43A047);
  static const Color storageVideos = Color(0xFFE53935);
  static const Color storageAudio = Color(0xFF8E24AA);
  static const Color storageDocuments = Color(0xFF1565C0);
  static const Color storageOther = Color(0xFF546E7A);
  static const Color storageFree = Color(0xFFE0E0E0);
}

/// Colores de la app (Material You seed + fallbacks)
class AppColors {
  AppColors._();

  /// Color semilla para Material You (azul Google)
  static const Color seedColor = Color(0xFF1565C0);

  static const Color surfaceVariantLight = Color(0xFFEEF2F7);
  static const Color surfaceVariantDark = Color(0xFF1E2A3A);
}

/// Constantes de espaciado
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

/// Constantes de bordes redondeados
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const BorderRadius cardRadius =
      BorderRadius.all(Radius.circular(md));
  static const BorderRadius chipRadius =
      BorderRadius.all(Radius.circular(20.0));
}

/// Límites y configuraciones de la app
class AppLimits {
  AppLimits._();

  static const int maxRecentFiles = 50;
  static const int maxSearchHistory = 20;
  static const int paginationSize = 100;
  static const int thumbnailCacheMaxMb = 128;
  static const int trashRetentionDays = 30;
}
