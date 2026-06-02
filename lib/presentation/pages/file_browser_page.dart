import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:lottie/lottie.dart';
import 'package:go_router/go_router.dart';
import '../router/app_router.dart';
import '../../core/constants/app_constants.dart';
import '../blocs/favorites_cubit.dart';
import '../../data/repositories/file_repository.dart';
import '../../domain/entities/file_item.dart';
import '../../domain/entities/clipboard_state.dart' as domain;
import '../blocs/file_browser_bloc.dart';
import '../blocs/app_cubits.dart';
import '../widgets/file_item_widgets.dart';
import 'file_operations.dart';

class FileBrowserPage extends StatelessWidget {
  const FileBrowserPage({
    super.key,
    required this.directoryPath,
  });

  final String directoryPath;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => FileBrowserBloc(
            fileRepository: FileRepository(),
          )..add(FileBrowserNavigateTo(directoryPath)),
        ),
        BlocProvider(create: (_) => SelectionCubit()),
      ],
      child: const _FileBrowserView(),
    );
  }
}

class _FileBrowserView extends StatelessWidget {
  const _FileBrowserView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SelectionCubit, SelectionState>(
      builder: (context, selectionState) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: selectionState.isActive
              ? _SelectionAppBar(selectionState: selectionState)
              : null,
          body: Column(
            children: [
              if (!selectionState.isActive) const _BrowserAppBar(),
              if (!selectionState.isActive) const _BreadcrumbsBar(),
              const Expanded(child: _FileListContent()),
              if (selectionState.isActive)
                _SelectionBottomBar(selectionState: selectionState),
              const _ClipboardIndicator(),
            ],
          ),
          floatingActionButton: !selectionState.isActive
              ? const _FileBrowserFAB()
              : null,
        );
      },
    );
  }
}

// ─── AppBar del navegador ─────────────────────────────────────────────────────

class _BrowserAppBar extends StatelessWidget {
  const _BrowserAppBar();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<FileBrowserBloc, FileBrowserState>(
      builder: (context, state) {
        final title = state is FileBrowserLoaded
            ? (state.breadcrumbs.isNotEmpty
                ? state.breadcrumbs.last.name
                : 'Archivos')
            : 'Archivos';

        return Container(
          color: colorScheme.surface,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + AppSpacing.xs,
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            children: [
              if (state is FileBrowserLoaded && state.breadcrumbs.length > 1)
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => context
                      .read<FileBrowserBloc>()
                      .add(const FileBrowserNavigateUp()),
                ),
              if (state is FileBrowserLoaded && state.breadcrumbs.length <= 1)
                const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.search_rounded),
                onPressed: () => context.push(AppRouter.search),
              ),
              _ViewToggleButton(),
              _SortMenuButton(),
            ],
          ),
        );
      },
    );
  }
}

// ─── Toggle vista ─────────────────────────────────────────────────────────────

class _ViewToggleButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FileBrowserBloc, FileBrowserState>(
      builder: (context, state) {
        if (state is! FileBrowserLoaded) return const SizedBox.shrink();
        final isGrid = state.viewMode == ViewMode.grid;
        return IconButton(
          icon: Icon(isGrid
              ? Icons.view_list_rounded
              : Icons.grid_view_rounded),
          onPressed: () => context
              .read<FileBrowserBloc>()
              .add(const FileBrowserToggleViewMode()),
          tooltip: isGrid ? 'Vista lista' : 'Vista cuadrícula',
        );
      },
    );
  }
}

// ─── Menú de ordenamiento ─────────────────────────────────────────────────────

class _SortMenuButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FileBrowserBloc, FileBrowserState>(
      builder: (context, state) {
        if (state is! FileBrowserLoaded) return const SizedBox.shrink();
        final sortBy = state.sortBy;
        final isDesc = state.sortDirection == SortDirection.descending;

        return PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          itemBuilder: (context) => [
            _sortItem(context, 'Nombre', 'name',
                sortBy == SortCriteria.name, isDesc),
            _sortItem(context, 'Fecha', 'date',
                sortBy == SortCriteria.date, isDesc),
            _sortItem(context, 'Tamaño', 'size',
                sortBy == SortCriteria.size, isDesc),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'hidden',
              child: Row(
                children: [
                  Icon(
                    state.showHidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(state.showHidden
                      ? 'Ocultar archivos ocultos'
                      : 'Mostrar archivos ocultos'),
                ],
              ),
            ),
          ],
          onSelected: (value) {
            final bloc = context.read<FileBrowserBloc>();
            switch (value) {
              case 'name':
                sortBy == SortCriteria.name
                    ? bloc.add(const FileBrowserToggleSortDirection())
                    : bloc.add(const FileBrowserChangeSortCriteria(
                        SortCriteria.name));
              case 'date':
                sortBy == SortCriteria.date
                    ? bloc.add(const FileBrowserToggleSortDirection())
                    : bloc.add(const FileBrowserChangeSortCriteria(
                        SortCriteria.date));
              case 'size':
                sortBy == SortCriteria.size
                    ? bloc.add(const FileBrowserToggleSortDirection())
                    : bloc.add(const FileBrowserChangeSortCriteria(
                        SortCriteria.size));
              case 'hidden':
                bloc.add(const FileBrowserToggleHidden());
            }
          },
        );
      },
    );
  }

  PopupMenuItem<String> _sortItem(
    BuildContext context,
    String label,
    String value,
    bool isSelected,
    bool isDesc,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          if (isSelected)
            Icon(
              isDesc
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              size: 18,
              color: colorScheme.primary,
            )
          else
            const SizedBox(width: 18),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? colorScheme.primary : null,
              fontWeight: isSelected ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Breadcrumbs ──────────────────────────────────────────────────────────────

// ─── Breadcrumbs ──────────────────────────────────────────────────────────────

class _BreadcrumbsBar extends StatelessWidget {
  const _BreadcrumbsBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FileBrowserBloc, FileBrowserState>(
      builder: (context, state) {
        if (state is! FileBrowserLoaded) return const SizedBox.shrink();
        final breadcrumbs = state.breadcrumbs;
        if (breadcrumbs.length <= 1) return const SizedBox.shrink();

        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;

        return Container(
          height: 36,
          color: colorScheme.surfaceContainerLow,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            itemCount: breadcrumbs.length,
            separatorBuilder: (_, __) => Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            itemBuilder: (context, index) {
              final crumb = breadcrumbs[index];
              final isLast = index == breadcrumbs.length - 1;
              return GestureDetector(
                onTap: isLast
                    ? null
                    : () => context
                        .read<FileBrowserBloc>()
                        .add(FileBrowserNavigateTo(crumb.path)),
                child: Center(
                  child: Text(
                    crumb.name,
                    style: textTheme.labelMedium?.copyWith(
                      color: isLast
                          ? colorScheme.onSurface
                          : colorScheme.primary,
                      fontWeight:
                          isLast ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ─── Contenido principal ──────────────────────────────────────────────────────

class _FileListContent extends StatefulWidget {
  const _FileListContent();

  @override
  State<_FileListContent> createState() => _FileListContentState();
}

class _FileListContentState extends State<_FileListContent> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<FileBrowserBloc>().add(const FileBrowserLoadMore());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FileBrowserBloc, FileBrowserState>(
      builder: (context, state) {
        return switch (state) {
          FileBrowserLoading() =>
            const Center(child: CircularProgressIndicator()),
          FileBrowserError(:final message) =>
            _ErrorState(message: message),
          FileBrowserLoaded(:final files, :final viewMode) => files.isEmpty
              ? const _EmptyState()
              : viewMode == ViewMode.list
                  ? _AnimatedFileList(files: files, scrollController: _scrollController)
                  : _AnimatedFileGrid(files: files, scrollController: _scrollController),
          _ => const Center(child: CircularProgressIndicator()),
        };
      },
    );
  }
}

// ─── Vista lista ──────────────────────────────────────────────────────────────

class _AnimatedFileList extends StatelessWidget {
  const _AnimatedFileList({required this.files, required this.scrollController});
  final List<FileItem> files;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final selectionCubit = context.read<SelectionCubit>();
    return AnimationLimiter(
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        itemCount: files.length,
        itemBuilder: (context, index) {
          final file = files[index];
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 375),
            child: SlideAnimation(
              horizontalOffset: 50,
              child: FadeInAnimation(
                child: BlocBuilder<SelectionCubit, SelectionState>(
                  builder: (context, selectionState) {
                    return FileListItem(
                      item: file,
                      isSelected: selectionState.isSelected(file),
                      onTap: () {
                        if (selectionState.isActive) {
                          selectionCubit.toggleItem(file);
                        } else if (file.isDirectory) {
                          context.read<FileBrowserBloc>().add(
                                FileBrowserNavigateTo(file.path));
                        } else {
                          FileOperations.openFile(context, file);
                        }
                      },
                      onLongPress: () => selectionCubit.toggleItem(file),
                      onMenuTap: () => _showContextMenu(context, file),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Vista cuadrícula ────────────────────────────────────────────────────────

class _AnimatedFileGrid extends StatelessWidget {
  const _AnimatedFileGrid({required this.files, required this.scrollController});
  final List<FileItem> files;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final selectionCubit = context.read<SelectionCubit>();
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final crossCount = isLandscape ? 5 : 3;

    return AnimationLimiter(
      child: GridView.builder(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.sm),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossCount,
          crossAxisSpacing: AppSpacing.xs,
          mainAxisSpacing: AppSpacing.xs,
          childAspectRatio: 0.85,
        ),
        itemCount: files.length,
        itemBuilder: (context, index) {
          final file = files[index];
          return AnimationConfiguration.staggeredGrid(
            position: index,
            duration: const Duration(milliseconds: 375),
            columnCount: crossCount,
            child: ScaleAnimation(
              child: FadeInAnimation(
                child: BlocBuilder<SelectionCubit, SelectionState>(
                  builder: (context, selectionState) {
                    return FileGridItem(
                      item: file,
                      isSelected: selectionState.isSelected(file),
                      onTap: () {
                        if (selectionState.isActive) {
                          selectionCubit.toggleItem(file);
                        } else if (file.isDirectory) {
                          context.read<FileBrowserBloc>().add(
                                FileBrowserNavigateTo(file.path));
                        } else {
                          FileOperations.openFile(context, file);
                        }
                      },
                      onLongPress: () => selectionCubit.toggleItem(file),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Estado vacío ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 150,
            child: Lottie.network(
              'https://assets9.lottiefiles.com/packages/lf20_ttvtey45.json',
              errorBuilder: (_, __, ___) => Icon(
                Icons.folder_open_rounded,
                size: 80,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Esta carpeta está vacía',
            style: textTheme.titleMedium
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ─── Estado de error ──────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline_rounded,
              size: 64, color: colorScheme.error),
          const SizedBox(height: AppSpacing.md),
          Text('No se pudo cargar el directorio',
              style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => context
                .read<FileBrowserBloc>()
                .add(const FileBrowserRefresh()),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

// ─── AppBar de selección ──────────────────────────────────────────────────────

class _SelectionAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _SelectionAppBar({required this.selectionState});
  final SelectionState selectionState;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectionCubit = context.read<SelectionCubit>();
    return AppBar(
      backgroundColor: colorScheme.secondaryContainer,
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        onPressed: selectionCubit.clearSelection,
      ),
      title: Text('${selectionState.count} seleccionado(s)'),
      actions: [
        BlocBuilder<FileBrowserBloc, FileBrowserState>(
          builder: (context, state) {
            final allFiles =
                state is FileBrowserLoaded ? state.files : <FileItem>[];
            return TextButton(
              onPressed: () => selectionCubit.selectAll(allFiles),
              child: const Text('Todos'),
            );
          },
        ),
      ],
    );
  }
}

// ─── Barra de acciones de selección ──────────────────────────────────────────

class _SelectionBottomBar extends StatelessWidget {
  const _SelectionBottomBar({required this.selectionState});
  final SelectionState selectionState;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final clipboardCubit = context.read<ClipboardCubit>();
    final selectionCubit = context.read<SelectionCubit>();
    final browserState = context.read<FileBrowserBloc>().state;
    final currentPath = browserState is FileBrowserLoaded
        ? browserState.currentPath
        : '';

    return Container(
      color: colorScheme.surfaceContainer,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _SelectionAction(
            icon: Icons.copy_rounded,
            label: 'Copiar',
            onTap: () {
              clipboardCubit.copy(selectionState.items, currentPath);
              selectionCubit.clearSelection();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    '${selectionState.count} elemento(s) copiado(s)'),
                duration: const Duration(seconds: 2),
              ));
            },
          ),
          _SelectionAction(
            icon: Icons.drive_file_move_rounded,
            label: 'Mover',
            onTap: () {
              clipboardCubit.cut(selectionState.items, currentPath);
              selectionCubit.clearSelection();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    '${selectionState.count} elemento(s) para mover'),
                duration: const Duration(seconds: 2),
              ));
            },
          ),
          _SelectionAction(
            icon: Icons.delete_outline_rounded,
            label: 'Eliminar',
            onTap: () => _showDeleteDialog(context),
          ),
          _SelectionAction(
            icon: Icons.more_horiz_rounded,
            label: 'Más',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    FileOperations.showDeleteDialog(context, selectionState.items);
  }
}

class _SelectionAction extends StatelessWidget {
  const _SelectionAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: colorScheme.onSurface, size: 24),
            const SizedBox(height: 2),
            Text(label,
                style: textTheme.labelSmall
                    ?.copyWith(color: colorScheme.onSurface)),
          ],
        ),
      ),
    );
  }
}

// ─── FAB con mini-menú ────────────────────────────────────────────────────────

class _FileBrowserFAB extends StatefulWidget {
  const _FileBrowserFAB();

  @override
  State<_FileBrowserFAB> createState() => _FileBrowserFABState();
}

class _FileBrowserFABState extends State<_FileBrowserFAB>
    with SingleTickerProviderStateMixin {
  bool _isOpen = false;
  late AnimationController _animController;
  late Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));
    _expandAnim = CurvedAnimation(
        parent: _animController, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _isOpen = !_isOpen);
    _isOpen ? _animController.forward() : _animController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ScaleTransition(
          scale: _expandAnim,
          child: FadeTransition(
            opacity: _expandAnim,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                BlocBuilder<FileBrowserBloc, FileBrowserState>(
                  builder: (context, state) {
                    if (state is! FileBrowserLoaded) return const SizedBox.shrink();
                    final currentPath = state.breadcrumbs.last.path;
                    return _MiniAction(
                      icon: Icons.create_new_folder_rounded,
                      label: 'Nueva carpeta',
                      onTap: () {
                        _toggle();
                        FileOperations.showCreateFolderDialog(context, currentPath);
                      },
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                BlocBuilder<ClipboardCubit, domain.ClipboardState>(
                  builder: (context, clipState) {
                    if (clipState.isEmpty) return const SizedBox.shrink();
                    return Column(
                      children: [
                        BlocBuilder<FileBrowserBloc, FileBrowserState>(
                          builder: (context, state) {
                            if (state is! FileBrowserLoaded) return const SizedBox.shrink();
                            final currentPath = state.breadcrumbs.last.path;
                            return _MiniAction(
                              icon: Icons.content_paste_rounded,
                              label: 'Pegar (${clipState.count})',
                              onTap: () {
                                _toggle();
                                FileOperations.pasteFromClipboard(
                                    context, context.read<ClipboardCubit>(), currentPath);
                              },
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        FloatingActionButton(
          onPressed: _toggle,
          child: AnimatedRotation(
            turns: _isOpen ? 0.125 : 0,
            duration: const Duration(milliseconds: 250),
            child: const Icon(Icons.add_rounded),
          ),
        ),
      ],
    );
  }

// Diálogo movido a FileOperations
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Text(label, style: textTheme.labelMedium),
        ),
        const SizedBox(width: AppSpacing.sm),
        FloatingActionButton.small(
            heroTag: label, onPressed: onTap, child: Icon(icon, size: 20)),
      ],
    );
  }
}

// ─── Indicador de portapapeles ────────────────────────────────────────────────

class _ClipboardIndicator extends StatelessWidget {
  const _ClipboardIndicator();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ClipboardCubit, domain.ClipboardState>(
      builder: (context, state) {
        if (state.isEmpty) return const SizedBox.shrink();
        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          color: colorScheme.tertiaryContainer,
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.md, 80),
          child: Row(
            children: [
              Icon(
                state.isCut
                    ? Icons.content_cut_rounded
                    : Icons.content_copy_rounded,
                size: 16,
                color: colorScheme.onTertiaryContainer,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${state.count} elemento(s) para '
                  '${state.isCut ? "mover" : "copiar"}',
                  style: textTheme.labelMedium
                      ?.copyWith(color: colorScheme.onTertiaryContainer),
                ),
              ),
              TextButton(
                onPressed: context.read<ClipboardCubit>().clear,
                child: Text('Cancelar',
                    style: TextStyle(
                        color: colorScheme.onTertiaryContainer)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Menú contextual ──────────────────────────────────────────────────────────

void _showContextMenu(BuildContext context, FileItem file) {
  final parentContext = context;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _ContextMenuSheet(file: file, parentContext: parentContext),
  );
}

class _ContextMenuSheet extends StatelessWidget {
  const _ContextMenuSheet({required this.file, required this.parentContext});
  final FileItem file;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(file.name,
                    style: textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ),
              const Divider(height: AppSpacing.lg),
              _ContextOption(
                  icon: Icons.open_in_new_rounded,
                  label: 'Abrir',
                  onTap: () {
                    Navigator.pop(context);
                    FileOperations.openFile(context, file);
                  }),
              _ContextOption(
                  icon: Icons.star_border_rounded,
                  label: 'Favoritos',
                  onTap: () {
                    Navigator.pop(context);
                    context.read<FavoritesCubit>().addFavorite(file.name, file.path);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Añadido a favoritos'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }),
              _ContextOption(
                  icon: Icons.share_rounded,
                  label: 'Compartir',
                  onTap: () {
                    Navigator.pop(context);
                    FileOperations.shareFiles([file]);
                  }),
              _ContextOption(
                  icon: Icons.copy_rounded,
                  label: 'Copiar',
                  onTap: () {
                    Navigator.pop(context);
                    final sourcePath = file.path.substring(0, file.path.lastIndexOf('/'));
                    context.read<ClipboardCubit>().copy([file], sourcePath);
                  }),
              _ContextOption(
                  icon: Icons.drive_file_move_rounded,
                  label: 'Mover',
                  onTap: () {
                    Navigator.pop(context);
                    final sourcePath = file.path.substring(0, file.path.lastIndexOf('/'));
                    context.read<ClipboardCubit>().cut([file], sourcePath);
                  }),
              _ContextOption(
                  icon: Icons.drive_file_rename_outline_rounded,
                  label: 'Renombrar',
                  onTap: () {
                    Navigator.pop(context);
                    FileOperations.showRenameDialog(parentContext, file);
                  }),
              _ContextOption(
                  icon: Icons.info_outline_rounded,
                  label: 'Propiedades',
                  onTap: () {
                    Navigator.pop(context);
                    FileOperations.showProperties(parentContext, file);
                  }),
              _ContextOption(
                icon: Icons.delete_outline_rounded,
                label: 'Eliminar',
                color: colorScheme.error,
                onTap: () {
                  Navigator.pop(context);
                  FileOperations.showDeleteDialog(parentContext, [file]);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContextOption extends StatelessWidget {
  const _ContextOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colorScheme.onSurface;
    return ListTile(
      leading: Icon(icon, color: effectiveColor, size: 22),
      title: Text(label, style: TextStyle(color: effectiveColor)),
      onTap: onTap,
    );
  }
}
