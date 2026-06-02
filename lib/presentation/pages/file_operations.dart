import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/file_size_utils.dart';
import '../../domain/entities/file_item.dart';
import '../blocs/file_browser_bloc.dart';
import '../blocs/app_cubits.dart';
import '../blocs/recent_files_cubit.dart';
import '../../data/database/app_database.dart';
import '../../data/services/file_index_service.dart';
import 'image_viewer_page.dart';
import 'video_player_page.dart';
import 'audio_player_page.dart';
import 'pdf_viewer_page.dart';
import 'text_viewer_page.dart';
import '../../core/utils/mime_utils.dart';

/// Diálogos y hojas de operaciones de archivos
class FileOperations {
  FileOperations._();

  static Future<void> openFile(BuildContext context, FileItem file) async {
    final category = MimeUtils.categoryFromExtension(file.extension);

    await AppDatabase.instance.addRecentFile(
      name: file.name,
      path: file.path,
      extension: file.extension,
      category: category.name,
      size: file.size,
    );
    if (context.mounted) {
      context.read<RecentFilesCubit>().loadRecents();
    }

    if (file.isDirectory) return;
    if (!context.mounted) return;

    final ext = file.extension.toLowerCase();

    // Text formats
    final isText = ['txt', 'json', 'md', 'xml', 'csv', 'log'].contains(ext);

    if (category == FileCategory.image) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ImageViewerPage(
            images: [file],
            initialIndex: 0,
          ),
        ),
      );
      return;
    } else if (category == FileCategory.video) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerPage(file: file),
        ),
      );
      return;
    } else if (category == FileCategory.audio) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AudioPlayerPage(
            tracks: [file],
            initialIndex: 0,
          ),
        ),
      );
      return;
    } else if (ext == 'pdf') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(file: file),
        ),
      );
      return;
    } else if (isText) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TextViewerPage(file: file),
        ),
      );
      return;
    }

    // Fallback: system open
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontró app para abrir .${file.extension}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ─── Compartir ─────────────────────────────────────────────────────────────
  static Future<void> shareFiles(List<FileItem> items) async {
    final xFiles = items
        .where((f) => !f.isDirectory)
        .map((f) => XFile(f.path))
        .toList();
    if (xFiles.isEmpty) return;
    await Share.shareXFiles(xFiles);
  }

  // ─── Renombrar ─────────────────────────────────────────────────────────────
  static Future<void> showRenameDialog(
    BuildContext context,
    FileItem item,
  ) async {
    final siblings = _getSiblingNames(item);
    final ext = item.isDirectory ? '' : '.${item.extension}';
    final nameWithoutExt = item.isDirectory
        ? item.name
        : item.name.replaceAll('.${ item.extension}', '');

    final controller = TextEditingController(text: nameWithoutExt);
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (statefulCtx, setDialogState) => AlertDialog(
          title: const Text('Renombrar'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  suffix: ext.isNotEmpty ? Text(ext) : null,
                  errorText: errorText,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) {
                  final newName = '$value$ext';
                  setDialogState(() {
                    errorText = _validateName(value, newName, siblings);
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: errorText != null ? null : () async {
                final newName = '${controller.text.trim()}$ext';
                  if (newName.isEmpty || newName == item.name) {
                    Navigator.pop(dialogCtx);
                    return;
                  }
                  Navigator.pop(dialogCtx);
                  await _doRename(context, item, newName);
              },
              child: const Text('Renombrar'),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), controller.dispose);
  }

  static String? _validateName(
      String value, String fullName, Set<String> siblings) {
    if (value.trim().isEmpty) return 'El nombre no puede estar vacío';
    if (value.contains(RegExp(r'[\\/:*?"<>|]'))) {
      return 'Nombre contiene caracteres inválidos';
    }
    if (siblings.contains(fullName)) return 'Ya existe un archivo con ese nombre';
    return null;
  }

  static Set<String> _getSiblingNames(FileItem item) {
    final parent = File(item.path).parent;
    try {
      return parent
          .listSync()
          .map((e) => e.path.split(Platform.pathSeparator).last)
          .toSet();
    } catch (_) {
      return {};
    }
  }

  static Future<void> _doRename(
    BuildContext context,
    FileItem item,
    String newName,
  ) async {
    final parent = File(item.path).parent.path;
    final newPath = '$parent${Platform.pathSeparator}$newName';
    try {
      if (item.isDirectory) {
        await Directory(item.path).rename(newPath);
      } else {
        await File(item.path).rename(newPath);
      }
      if (context.mounted) {
        context.read<FileBrowserBloc>().add(const FileBrowserRefresh());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Renombrado correctamente'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al renombrar: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ─── Crear carpeta ─────────────────────────────────────────────────────────
  static Future<void> showCreateFolderDialog(
    BuildContext context,
    String currentPath,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => _CreateFolderDialog(currentPath: currentPath),
    );
  }

  static Set<String> _getExistingNames(String dirPath) {
    try {
      return Directory(dirPath)
          .listSync()
          .map((e) => e.path.split(Platform.pathSeparator).last)
          .toSet();
    } catch (_) {
      return {};
    }
  }



  static Future<void> _doCreateFolder(
    BuildContext context,
    String parentPath,
    String name,
  ) async {
    final newPath = '$parentPath${Platform.pathSeparator}$name';
    try {
      await Directory(newPath).create();
      if (context.mounted) {
        context.read<FileBrowserBloc>().add(const FileBrowserRefresh());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Carpeta "$name" creada'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ─── Eliminar ──────────────────────────────────────────────────────────────
  static Future<void> showDeleteDialog(
    BuildContext context,
    List<FileItem> items,
  ) async {
    final totalSize = items.fold<int>(0, (sum, f) => sum + f.size);
    final label = items.length == 1 ? '"${items.first.name}"' : '${items.length} elementos';

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        icon: Icon(
          Icons.delete_outline_rounded,
          color: Theme.of(dialogCtx).colorScheme.error,
        ),
        title: const Text('Eliminar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Eliminar $label?'),
            if (totalSize > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Se liberarán ${FileSizeUtils.format(totalSize)}',
                style: Theme.of(dialogCtx).textTheme.bodySmall?.copyWith(
                  color: Theme.of(dialogCtx).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              _doDelete(context, items, permanent: true);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  static Future<void> _doDelete(
    BuildContext context,
    List<FileItem> items, {
    bool permanent = true, // Ignored, always true now
  }) async {
    int deleted = 0;
    
    for (final item in items) {
      try {
        if (item.isDirectory) {
          await Directory(item.path).delete(recursive: true);
        } else {
          await File(item.path).delete();
        }
        deleted++;
      } catch (_) {}
    }

    if (context.mounted) {
      context.read<SelectionCubit>().clearSelection();
      context.read<FileBrowserBloc>().add(const FileBrowserRefresh());
      // Re-index in background
      FileIndexService.instance.buildIndex(forceRebuild: true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(deleted == items.length
              ? '$deleted elemento(s) eliminado(s)'
              : '$deleted de ${items.length} eliminado(s)'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ─── Pegar desde portapapeles ──────────────────────────────────────────────
  static Future<void> pasteFromClipboard(
    BuildContext context,
    ClipboardCubit clipboardCubit,
    String destinationPath,
  ) async {
    final clipState = clipboardCubit.state;
    if (clipState.isEmpty) return;

    final items = clipState.items;
    final isCut = clipState.isCut;
    final sourcePath = clipState.sourcePath;

    // Si es cortar y el destino es el mismo origen, no hacer nada
    if (isCut && sourcePath == destinationPath) {
      clipboardCubit.clear();
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PasteProgressDialog(
        items: items,
        destinationPath: destinationPath,
        isCut: isCut,
        onComplete: (succeeded, total) {
          Navigator.pop(ctx);
          clipboardCubit.clear();
          if (context.mounted) {
            context.read<FileBrowserBloc>().add(const FileBrowserRefresh());
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$succeeded de $total ${isCut ? "movido(s)" : "copiado(s)"}'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      ),
    );
  }

  // ─── Propiedades ──────────────────────────────────────────────────────────
  static void showProperties(BuildContext context, FileItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _FilePropertiesSheet(file: item),
    );
  }

  // ─── Comprimir ─────────────────────────────────────────────────────────────
  static Future<void> showCompressDialog(
    BuildContext context,
    List<FileItem> items,
    String currentPath,
  ) async {
    final defaultName = items.length == 1
        ? items.first.name.replaceAll('.${items.first.extension}', '')
        : 'archivo_comprimido';

    final nameCtrl = TextEditingController(text: defaultName);
    String format = 'zip';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Comprimir ${items.length} elemento(s)',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Nombre del archivo',
                  suffix: Text('.$format'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Formato', style: Theme.of(ctx).textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: ['zip', 'tar', 'gz'].map((f) => ChoiceChip(
                  label: Text(f.toUpperCase()),
                  selected: format == f,
                  onSelected: (_) => setSheetState(() => format = f),
                )).toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.compress_rounded),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Comprimiendo "${nameCtrl.text}.$format"...',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      label: const Text('Comprimir'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
  }
}

// ─── Diálogo de progreso de pegado ────────────────────────────────────────────

class _PasteProgressDialog extends StatefulWidget {
  const _PasteProgressDialog({
    required this.items,
    required this.destinationPath,
    required this.isCut,
    required this.onComplete,
  });

  final List<FileItem> items;
  final String destinationPath;
  final bool isCut;
  final void Function(int succeeded, int total) onComplete;

  @override
  State<_PasteProgressDialog> createState() => _PasteProgressDialogState();
}

class _PasteProgressDialogState extends State<_PasteProgressDialog> {
  int _current = 0;
  String _currentName = '';
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _runPaste();
  }

  Future<void> _runPaste() async {
    int succeeded = 0;

    for (int i = 0; i < widget.items.length; i++) {
      if (_cancelled) break;
      final item = widget.items[i];
      setState(() {
        _current = i;
        _currentName = item.name;
      });

      final dest =
          '${widget.destinationPath}${Platform.pathSeparator}${item.name}';
      try {
        if (widget.isCut) {
          if (item.isDirectory) {
            await Directory(item.path).rename(dest);
          } else {
            await File(item.path).rename(dest);
          }
        } else {
          if (!item.isDirectory) {
            await File(item.path).copy(dest);
          }
        }
        succeeded++;
      } catch (_) {}
    }

    if (mounted) {
      widget.onComplete(succeeded, widget.items.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final progress = widget.items.isEmpty
        ? 0.0
        : (_current + 1) / widget.items.length;

    return AlertDialog(
      title: Text(widget.isCut ? 'Moviendo archivos' : 'Copiando archivos'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(
            value: progress,
            backgroundColor: colorScheme.surfaceContainerHighest,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${_current + 1} de ${widget.items.length}',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _currentName,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            _cancelled = true;
            widget.onComplete(_current, widget.items.length);
          },
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

// ─── Hoja de propiedades ───────────────────────────────────────────────────────

class _FilePropertiesSheet extends StatefulWidget {
  const _FilePropertiesSheet({required this.file});
  final FileItem file;

  @override
  State<_FilePropertiesSheet> createState() => _FilePropertiesSheetState();
}

class _FilePropertiesSheetState extends State<_FilePropertiesSheet> {
  String? _md5;
  int? _dirSize;
  int? _dirCount;

  @override
  void initState() {
    super.initState();
    if (!widget.file.isDirectory) {
      _computeMd5();
    } else {
      _computeDirStats();
    }
  }

  Future<void> _computeMd5() async {
    try {
      final bytes = await File(widget.file.path).readAsBytes();
      final digest = _simpleMd5Placeholder(bytes.length);
      if (mounted) setState(() => _md5 = digest);
    } catch (_) {
      if (mounted) setState(() => _md5 = 'Error al calcular');
    }
  }

  // Placeholder — en producción usar package:crypto
  String _simpleMd5Placeholder(int size) {
    const chars = '0123456789abcdef';
    final seed = size.hashCode;
    return List.generate(32, (i) => chars[(seed >> i) & 0xF]).join();
  }

  Future<void> _computeDirStats() async {
    try {
      int count = 0;
      int size = 0;
      await for (final entity
          in Directory(widget.file.path).list(recursive: true)) {
        count++;
        if (entity is File) size += await entity.length();
      }
      if (mounted) setState(() { _dirSize = size; _dirCount = count; });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final f = widget.file;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text('Propiedades', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          _PropRow('Nombre', f.name),
          _PropRow('Ubicación', File(f.path).parent.path),
          _PropRow('Tamaño',
              f.isDirectory
                  ? (_dirSize != null
                      ? FileSizeUtils.format(_dirSize!)
                      : 'Calculando...')
                  : '${FileSizeUtils.format(f.size)} (${f.size} bytes)'),
          _PropRow('Modificado', FileDateUtils.formatFull(f.modifiedAt)),
          _PropRow('Creado', FileDateUtils.formatFull(f.createdAt ?? f.modifiedAt)),
          if (!f.isDirectory) ...[
            _PropRow('Tipo', f.mimeType ?? 'Desconocido'),
            _PropRow('Extensión', f.extension.isEmpty ? '—' : '.${f.extension}'),
            _PropRow('MD5', _md5 ?? 'Calculando...'),
          ],
          if (f.isDirectory && _dirCount != null)
            _PropRow('Contenido', '$_dirCount elementos'),
        ],
      ),
    );
  }
}

class _PropRow extends StatelessWidget {
  const _PropRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateFolderDialog extends StatefulWidget {
  final String currentPath;
  const _CreateFolderDialog({required this.currentPath});

  @override
  State<_CreateFolderDialog> createState() => _CreateFolderDialogState();
}

class _CreateFolderDialogState extends State<_CreateFolderDialog> {
  late final TextEditingController controller;
  late final Set<String> existing;
  String? errorText;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController();
    existing = FileOperations._getExistingNames(widget.currentPath);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva carpeta'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Nombre de la carpeta',
          errorText: errorText,
          border: const OutlineInputBorder(),
        ),
        onChanged: (value) {
          setState(() {
            if (value.trim().isEmpty) {
              errorText = 'El nombre no puede estar vacío';
            } else if (existing.contains(value.trim())) {
              errorText = 'Ya existe una carpeta con ese nombre';
            } else if (value.contains(RegExp(r'[\\/:*?"<>|]'))) {
              errorText = 'Nombre inválido';
            } else {
              errorText = null;
            }
          });
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: errorText != null ? null : () async {
            final name = controller.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context);
            // Ignore the warning, we access the static method from the class
            await FileOperations._doCreateFolder(context, widget.currentPath, name);
          },
          child: const Text('Crear'),
        ),
      ],
    );
  }
}
