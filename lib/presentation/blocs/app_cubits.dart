import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/file_item.dart';
import '../../domain/entities/clipboard_state.dart' as domain;

/// Cubit para manejar la selección múltiple de archivos
class SelectionCubit extends Cubit<SelectionState> {
  SelectionCubit() : super(const SelectionState());

  /// Activa el modo selección con el primer ítem
  void startSelection(FileItem item) {
    emit(SelectionState(
      isActive: true,
      selectedItems: {item.path: item},
    ));
  }

  /// Alterna la selección de un ítem
  void toggleItem(FileItem item) {
    if (!state.isActive) {
      startSelection(item);
      return;
    }

    final newSelected = Map<String, FileItem>.from(state.selectedItems);
    if (newSelected.containsKey(item.path)) {
      newSelected.remove(item.path);
    } else {
      newSelected[item.path] = item;
    }

    if (newSelected.isEmpty) {
      emit(const SelectionState());
    } else {
      emit(state.copyWith(selectedItems: newSelected));
    }
  }

  /// Selecciona todos los ítems
  void selectAll(List<FileItem> items) {
    final newSelected = {for (final item in items) item.path: item};
    emit(SelectionState(isActive: true, selectedItems: newSelected));
  }

  /// Invierte la selección
  void invertSelection(List<FileItem> allItems) {
    final newSelected = <String, FileItem>{};
    for (final item in allItems) {
      if (!state.selectedItems.containsKey(item.path)) {
        newSelected[item.path] = item;
      }
    }
    emit(state.copyWith(selectedItems: newSelected));
  }

  /// Cancela la selección
  void clearSelection() {
    emit(const SelectionState());
  }
}

/// Estado de la selección múltiple
class SelectionState {
  const SelectionState({
    this.isActive = false,
    this.selectedItems = const {},
  });

  final bool isActive;
  final Map<String, FileItem> selectedItems;

  List<FileItem> get items => selectedItems.values.toList();
  int get count => selectedItems.length;

  bool isSelected(FileItem item) => selectedItems.containsKey(item.path);

  SelectionState copyWith({
    bool? isActive,
    Map<String, FileItem>? selectedItems,
  }) {
    return SelectionState(
      isActive: isActive ?? this.isActive,
      selectedItems: selectedItems ?? this.selectedItems,
    );
  }
}

/// Cubit para el portapapeles interno
class ClipboardCubit extends Cubit<domain.ClipboardState> {
  ClipboardCubit() : super(domain.ClipboardState.empty);

  void copy(List<FileItem> items, String sourcePath) {
    emit(domain.ClipboardState(
      items: items,
      isCut: false,
      sourcePath: sourcePath,
    ));
  }

  void cut(List<FileItem> items, String sourcePath) {
    emit(domain.ClipboardState(
      items: items,
      isCut: true,
      sourcePath: sourcePath,
    ));
  }

  void clear() {
    emit(domain.ClipboardState.empty);
  }
}

/// Cubit para el almacenamiento
class StorageCubit extends Cubit<StorageLoadState> {
  StorageCubit() : super(const StorageLoadState.initial());

  void setLoading() {
    emit(const StorageLoadState.loading());
  }

  void setLoaded(
    int totalBytes,
    int usedBytes,
    int freeBytes, {
    int imagesBytes = 0,
    int videosBytes = 0,
    int audioBytes = 0,
    int documentsBytes = 0,
    int otherBytes = 0,
  }) {
    emit(StorageLoadState.loaded(
      totalBytes: totalBytes,
      usedBytes: usedBytes,
      freeBytes: freeBytes,
      imagesBytes: imagesBytes,
      videosBytes: videosBytes,
      audioBytes: audioBytes,
      documentsBytes: documentsBytes,
      otherBytes: otherBytes,
    ));
  }

  void setError(String message) {
    emit(StorageLoadState.error(message));
  }
}

/// Estado del almacenamiento interno del dispositivo
enum StorageStatus { initial, loading, loaded, error }

class StorageLoadState {
  const StorageLoadState.initial()
      : status = StorageStatus.initial,
        totalBytes = 0,
        usedBytes = 0,
        freeBytes = 0,
        imagesBytes = 0,
        videosBytes = 0,
        audioBytes = 0,
        documentsBytes = 0,
        otherBytes = 0,
        errorMessage = null;

  const StorageLoadState.loading()
      : status = StorageStatus.loading,
        totalBytes = 0,
        usedBytes = 0,
        freeBytes = 0,
        imagesBytes = 0,
        videosBytes = 0,
        audioBytes = 0,
        documentsBytes = 0,
        otherBytes = 0,
        errorMessage = null;

  const StorageLoadState.loaded({
    required this.totalBytes,
    required this.usedBytes,
    required this.freeBytes,
    this.imagesBytes = 0,
    this.videosBytes = 0,
    this.audioBytes = 0,
    this.documentsBytes = 0,
    this.otherBytes = 0,
  })  : status = StorageStatus.loaded,
        errorMessage = null;

  const StorageLoadState.error(String message)
      : status = StorageStatus.error,
        errorMessage = message,
        totalBytes = 0,
        usedBytes = 0,
        freeBytes = 0,
        imagesBytes = 0,
        videosBytes = 0,
        audioBytes = 0,
        documentsBytes = 0,
        otherBytes = 0;

  final StorageStatus status;
  final int totalBytes;
  final int usedBytes;
  final int freeBytes;
  final int imagesBytes;
  final int videosBytes;
  final int audioBytes;
  final int documentsBytes;
  final int otherBytes;
  final String? errorMessage;

  bool get isLoading => status == StorageStatus.loading;
  bool get isLoaded => status == StorageStatus.loaded;
  bool get hasError => status == StorageStatus.error;
}
