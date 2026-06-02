import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/repositories/file_repository.dart';
import '../../../domain/entities/file_item.dart';

// ─── Estados ────────────────────────────────────────────────────────────────

abstract class FileBrowserState extends Equatable {
  const FileBrowserState();
  @override
  List<Object?> get props => [];
}

class FileBrowserInitial extends FileBrowserState {
  const FileBrowserInitial();
}

class FileBrowserLoading extends FileBrowserState {
  const FileBrowserLoading();
}

class FileBrowserLoaded extends FileBrowserState {
  const FileBrowserLoaded({
    required this.currentPath,
    required this.allFiles,
    required this.breadcrumbs,
    this.displayedCount = 100,
    this.showHidden = false,
    this.viewMode = ViewMode.list,
    this.sortBy = SortCriteria.name,
    this.sortDirection = SortDirection.ascending,
  });

  final String currentPath;
  final List<FileItem> allFiles;
  final List<BreadcrumbItem> breadcrumbs;
  final int displayedCount;
  final bool showHidden;
  final ViewMode viewMode;
  final SortCriteria sortBy;
  final SortDirection sortDirection;

  List<FileItem> get files => allFiles.length > 500
      ? allFiles.take(displayedCount).toList()
      : allFiles;

  FileBrowserLoaded copyWith({
    String? currentPath,
    List<FileItem>? allFiles,
    List<BreadcrumbItem>? breadcrumbs,
    int? displayedCount,
    bool? showHidden,
    ViewMode? viewMode,
    SortCriteria? sortBy,
    SortDirection? sortDirection,
  }) {
    return FileBrowserLoaded(
      currentPath: currentPath ?? this.currentPath,
      allFiles: allFiles ?? this.allFiles,
      breadcrumbs: breadcrumbs ?? this.breadcrumbs,
      displayedCount: displayedCount ?? this.displayedCount,
      showHidden: showHidden ?? this.showHidden,
      viewMode: viewMode ?? this.viewMode,
      sortBy: sortBy ?? this.sortBy,
      sortDirection: sortDirection ?? this.sortDirection,
    );
  }

  @override
  List<Object?> get props => [
        currentPath,
        allFiles,
        breadcrumbs,
        displayedCount,
        showHidden,
        viewMode,
        sortBy,
        sortDirection,
      ];
}

class FileBrowserError extends FileBrowserState {
  const FileBrowserError(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

// ─── Modelos auxiliares ──────────────────────────────────────────────────────

enum ViewMode { list, grid }

class BreadcrumbItem extends Equatable {
  const BreadcrumbItem({required this.name, required this.path});
  final String name;
  final String path;
  @override
  List<Object?> get props => [path];
}

// ─── Eventos ────────────────────────────────────────────────────────────────

abstract class FileBrowserEvent extends Equatable {
  const FileBrowserEvent();
  @override
  List<Object?> get props => [];
}

class FileBrowserNavigateTo extends FileBrowserEvent {
  const FileBrowserNavigateTo(this.path);
  final String path;
  @override
  List<Object?> get props => [path];
}

class FileBrowserNavigateUp extends FileBrowserEvent {
  const FileBrowserNavigateUp();
}

class FileBrowserRefresh extends FileBrowserEvent {
  const FileBrowserRefresh();
}

class FileBrowserLoadMore extends FileBrowserEvent {
  const FileBrowserLoadMore();
}

class FileBrowserToggleHidden extends FileBrowserEvent {
  const FileBrowserToggleHidden();
}

class FileBrowserToggleViewMode extends FileBrowserEvent {
  const FileBrowserToggleViewMode();
}

class FileBrowserChangeSortCriteria extends FileBrowserEvent {
  const FileBrowserChangeSortCriteria(this.criteria);
  final SortCriteria criteria;
  @override
  List<Object?> get props => [criteria];
}

class FileBrowserToggleSortDirection extends FileBrowserEvent {
  const FileBrowserToggleSortDirection();
}

// ─── BLoC ────────────────────────────────────────────────────────────────────

class FileBrowserBloc extends Bloc<FileBrowserEvent, FileBrowserState> {
  FileBrowserBloc({required FileRepository fileRepository})
      : _fileRepository = fileRepository,
        super(const FileBrowserInitial()) {
    on<FileBrowserNavigateTo>(_onNavigateTo);
    on<FileBrowserNavigateUp>(_onNavigateUp);
    on<FileBrowserRefresh>(_onRefresh);
    on<FileBrowserLoadMore>(_onLoadMore);
    on<FileBrowserToggleHidden>(_onToggleHidden);
    on<FileBrowserToggleViewMode>(_onToggleViewMode);
    on<FileBrowserChangeSortCriteria>(_onChangeSortCriteria);
    on<FileBrowserToggleSortDirection>(_onToggleSortDirection);
  }

  final FileRepository _fileRepository;

  static const String _rootPath = '/storage/emulated/0';

  Future<void> _onNavigateTo(
    FileBrowserNavigateTo event,
    Emitter<FileBrowserState> emit,
  ) async {
    final currentState = state;
    final showHidden = currentState is FileBrowserLoaded
        ? currentState.showHidden
        : false;
    final viewMode = currentState is FileBrowserLoaded
        ? currentState.viewMode
        : ViewMode.list;
    final sortBy = currentState is FileBrowserLoaded
        ? currentState.sortBy
        : SortCriteria.name;
    final sortDirection = currentState is FileBrowserLoaded
        ? currentState.sortDirection
        : SortDirection.ascending;

    emit(const FileBrowserLoading());

    try {
      final files = await _fileRepository.getFiles(
        path: event.path,
        showHidden: showHidden,
        sortBy: sortBy,
        sortDirection: sortDirection,
      );

      emit(FileBrowserLoaded(
        currentPath: event.path,
        allFiles: files,
        breadcrumbs: _buildBreadcrumbs(event.path),
        displayedCount: 100,
        showHidden: showHidden,
        viewMode: viewMode,
        sortBy: sortBy,
        sortDirection: sortDirection,
      ));
    } catch (e) {
      emit(FileBrowserError('Error al cargar el directorio: $e'));
    }
  }

  Future<void> _onNavigateUp(
    FileBrowserNavigateUp event,
    Emitter<FileBrowserState> emit,
  ) async {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      final parentPath = _getParentPath(current.currentPath);
      if (parentPath != null) {
        add(FileBrowserNavigateTo(parentPath));
      }
    }
  }

  Future<void> _onRefresh(
    FileBrowserRefresh event,
    Emitter<FileBrowserState> emit,
  ) async {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      add(FileBrowserNavigateTo(current.currentPath));
    }
  }

  void _onLoadMore(
    FileBrowserLoadMore event,
    Emitter<FileBrowserState> emit,
  ) {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      if (current.allFiles.length > 500 &&
          current.displayedCount < current.allFiles.length) {
        emit(current.copyWith(displayedCount: current.displayedCount + 100));
      }
    }
  }

  void _onToggleHidden(
    FileBrowserToggleHidden event,
    Emitter<FileBrowserState> emit,
  ) {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      final newShowHidden = !current.showHidden;
      emit(current.copyWith(showHidden: newShowHidden));
      add(FileBrowserNavigateTo(current.currentPath));
    }
  }

  void _onToggleViewMode(
    FileBrowserToggleViewMode event,
    Emitter<FileBrowserState> emit,
  ) {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      final newMode = current.viewMode == ViewMode.list
          ? ViewMode.grid
          : ViewMode.list;
      emit(current.copyWith(viewMode: newMode));
    }
  }

  Future<void> _onChangeSortCriteria(
    FileBrowserChangeSortCriteria event,
    Emitter<FileBrowserState> emit,
  ) async {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      emit(current.copyWith(sortBy: event.criteria));
      add(FileBrowserNavigateTo(current.currentPath));
    }
  }

  void _onToggleSortDirection(
    FileBrowserToggleSortDirection event,
    Emitter<FileBrowserState> emit,
  ) {
    if (state is FileBrowserLoaded) {
      final current = state as FileBrowserLoaded;
      final newDir = current.sortDirection == SortDirection.ascending
          ? SortDirection.descending
          : SortDirection.ascending;
      emit(current.copyWith(sortDirection: newDir));
      add(FileBrowserNavigateTo(current.currentPath));
    }
  }

  List<BreadcrumbItem> _buildBreadcrumbs(String path) {
    final breadcrumbs = <BreadcrumbItem>[];
    final normalized = path.replaceAll('\\', '/');

    // Agregar raíz
    breadcrumbs.add(const BreadcrumbItem(
      name: 'Almacenamiento interno',
      path: _rootPath,
    ));

    if (normalized == _rootPath) return breadcrumbs;

    // Construir segmentos intermedios
    final relativePath = normalized.replaceFirst(_rootPath, '');
    final segments = relativePath.split('/')
        .where((s) => s.isNotEmpty)
        .toList();

    String currentPath = _rootPath;
    for (final segment in segments) {
      currentPath = '$currentPath/$segment';
      breadcrumbs.add(BreadcrumbItem(name: segment, path: currentPath));
    }

    return breadcrumbs;
  }

  String? _getParentPath(String path) {
    if (path == _rootPath) return null;
    final lastSlash = path.lastIndexOf('/');
    if (lastSlash <= 0) return null;
    final parent = path.substring(0, lastSlash);
    return parent.isEmpty ? '/' : parent;
  }
}
