import 'package:equatable/equatable.dart';

/// Información del almacenamiento del dispositivo
class StorageInfo extends Equatable {
  const StorageInfo({
    required this.totalBytes,
    required this.usedBytes,
    required this.freeBytes,
    this.imagesBytes = 0,
    this.videosBytes = 0,
    this.audioBytes = 0,
    this.documentsBytes = 0,
    this.otherBytes = 0,
    this.externalStoragePath,
    this.hasExternalStorage = false,
  });

  final int totalBytes;
  final int usedBytes;
  final int freeBytes;
  final int imagesBytes;
  final int videosBytes;
  final int audioBytes;
  final int documentsBytes;
  final int otherBytes;
  final String? externalStoragePath;
  final bool hasExternalStorage;

  /// Porcentaje de espacio usado (0.0 a 1.0)
  double get usedPercent =>
      totalBytes > 0 ? usedBytes / totalBytes : 0.0;

  /// Porcentaje por categoría (relativo al total)
  double get imagesPercent =>
      totalBytes > 0 ? imagesBytes / totalBytes : 0.0;
  double get videosPercent =>
      totalBytes > 0 ? videosBytes / totalBytes : 0.0;
  double get audioPercent =>
      totalBytes > 0 ? audioBytes / totalBytes : 0.0;
  double get documentsPercent =>
      totalBytes > 0 ? documentsBytes / totalBytes : 0.0;
  double get otherPercent =>
      totalBytes > 0 ? otherBytes / totalBytes : 0.0;
  double get freePercent =>
      totalBytes > 0 ? freeBytes / totalBytes : 0.0;

  static const empty = StorageInfo(
    totalBytes: 0,
    usedBytes: 0,
    freeBytes: 0,
  );

  @override
  List<Object?> get props => [
        totalBytes,
        usedBytes,
        freeBytes,
        imagesBytes,
        videosBytes,
        audioBytes,
        documentsBytes,
        otherBytes,
      ];
}
