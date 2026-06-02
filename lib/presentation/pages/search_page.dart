import 'dart:io';
import 'package:flutter/material.dart';

import 'package:lottie/lottie.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/file_size_utils.dart';
import '../../core/utils/mime_utils.dart';
import '../../domain/entities/file_item.dart';
import '../../data/services/file_index_service.dart';
import 'file_operations.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  String _query = '';
  bool _searching = false;

  List<FileItem> _results = [];

  // Filtros rápidos
  final Set<FileCategory> _categoryFilters = {};

  // Historial
  final List<String> _history = [];

  // Debounce
  DateTime? _lastSearch;

  static const _basePath = '/storage/emulated/0';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    final now = DateTime.now();
    _lastSearch = now;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_lastSearch == now && mounted) {
        _runSearch();
      }
    });
  }

  void _toggleCategory(FileCategory category) {
    setState(() {
      if (_categoryFilters.contains(category)) {
        _categoryFilters.remove(category);
      } else {
        _categoryFilters.add(category);
      }
    });
    _runSearch();
  }

  Future<void> _runSearch() async {
    final hasFilters = _categoryFilters.isNotEmpty;
    if (_query.trim().isEmpty && !hasFilters) {
      if (mounted) setState(() { _results = []; _searching = false; });
      return;
    }

    setState(() => _searching = true);

    final q = _query.toLowerCase().trim();

    // Determine if we need to search a specific category from quick filters
    String? categoryString;
    if (_categoryFilters.length == 1) {
      categoryString = _categoryFilters.first.name;
    }

    final indexedFiles = await FileIndexService.instance.searchIndex(q, category: categoryString);
    
    final results = <FileItem>[];
    for (final idx in indexedFiles) {
        final item = FileItem(
          name: idx.name,
          path: idx.path,
          isDirectory: idx.isDirectory,
          size: idx.size,
          modifiedAt: idx.modifiedAt,
          createdAt: idx.modifiedAt,
          extension: idx.extension,
          mimeType: idx.isDirectory ? null : MimeUtils.mimeFromExtension(idx.extension),
        );

        // Aplicar filtros adicionales
        if (_categoryFilters.length > 1 && !_categoryFilters.contains(item.category)) {
          continue;
        }

        results.add(item);
    }

    if (mounted) {
      setState(() {
        _results = results;
        _searching = false;
      });

      // Guardar en historial
      if (!_history.contains(_query)) {
        _history.insert(0, _query);
        if (_history.length > 20) _history.removeLast();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ─── Barra de búsqueda ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: SearchBar(
                controller: _controller,
                hintText: 'Buscar archivos...',
                leading: const Icon(Icons.search_rounded),
                trailing: [
                  if (_query.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _controller.clear();
                        setState(() { _query = ''; _results = []; });
                      },
                    ),
                ],
                onChanged: _onQueryChanged,
                onSubmitted: (_) => _runSearch(),
              ),
            ),

            // ─── Filtros rápidos por categoría ──────────────────────────
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                children: [
                  _CategoryChip(
                    label: 'Imágenes',
                    icon: Icons.image_rounded,
                    category: FileCategory.image,
                    selected: _categoryFilters.contains(FileCategory.image),
                    onTap: () => _toggleCategory(FileCategory.image),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _CategoryChip(
                    label: 'Videos',
                    icon: Icons.video_file_rounded,
                    category: FileCategory.video,
                    selected: _categoryFilters.contains(FileCategory.video),
                    onTap: () => _toggleCategory(FileCategory.video),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _CategoryChip(
                    label: 'Audio',
                    icon: Icons.audio_file_rounded,
                    category: FileCategory.audio,
                    selected: _categoryFilters.contains(FileCategory.audio),
                    onTap: () => _toggleCategory(FileCategory.audio),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _CategoryChip(
                    label: 'Docs',
                    icon: Icons.description_rounded,
                    category: FileCategory.document,
                    selected: _categoryFilters.contains(FileCategory.document),
                    onTap: () => _toggleCategory(FileCategory.document),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _CategoryChip(
                    label: 'ZIP',
                    icon: Icons.folder_zip_rounded,
                    category: FileCategory.archive,
                    selected: _categoryFilters.contains(FileCategory.archive),
                    onTap: () => _toggleCategory(FileCategory.archive),
                  ),
                ],
              ),
            ),


            // ─── Contenido principal ─────────────────────────────────────
            Expanded(
              child: _query.isEmpty
                  ? _HistoryView(
                      history: _history,
                      onTap: (q) {
                        _controller.text = q;
                        setState(() => _query = q);
                        _runSearch();
                      },
                      onDelete: (q) => setState(() => _history.remove(q)),
                      onClearAll: () => setState(() => _history.clear()),
                    )
                  : _searching
                      ? const Center(child: CircularProgressIndicator())
                      : _results.isEmpty
                          ? _NoResults(query: _query)
                          : _ResultsList(
                              results: _results,
                              query: _query,
                            ),
            ),
          ],
        ),
      ),
    );
  }

}

// ─── Enums de filtros ──────────────────────────────────────────────────────────

enum _DateFilter { any, today, thisWeek, thisMonth }
enum _SizeFilter { any, small, medium, large }

// ─── Chip de categoría ─────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final FileCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = MimeUtils.colorForCategory(category);
    return FilterChip(
      avatar: Icon(icon, size: 16, color: selected ? color : null),
      label: Text(label),
      selected: selected,
      selectedColor: color.withValues(alpha: 0.15),
      checkmarkColor: color,
      onSelected: (_) => onTap(),
    );
  }
}

// ─── Vista de historial ────────────────────────────────────────────────────────

class _HistoryView extends StatelessWidget {
  const _HistoryView({
    required this.history,
    required this.onTap,
    required this.onDelete,
    required this.onClearAll,
  });

  final List<String> history;
  final void Function(String) onTap;
  final void Function(String) onDelete;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 150,
              child: Lottie.network(
                'https://assets9.lottiefiles.com/packages/lf20_ttvtey45.json',
                errorBuilder: (_, __, ___) => Icon(
                  Icons.search_off_rounded,
                  size: 80,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Busca archivos, fotos, música...',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Búsquedas recientes', style: textTheme.titleSmall),
              TextButton(
                onPressed: onClearAll,
                child: const Text('Borrar todo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: history.length,
            itemBuilder: (ctx, i) {
              final q = history[i];
              return ListTile(
                leading: Icon(
                  Icons.history_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                title: Text(q),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  onPressed: () => onDelete(q),
                ),
                onTap: () => onTap(q),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Sin resultados ────────────────────────────────────────────────────────────

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Sin resultados para "$query"',
            style: textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Prueba con otros términos o ajusta los filtros',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Lista de resultados ───────────────────────────────────────────────────────

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.results, required this.query});
  final List<FileItem> results;
  final String query;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Text(
                '${results.length} resultado(s)',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: results.length,
            itemBuilder: (ctx, i) {
              final item = results[i];
              final category = item.category;
              final color = MimeUtils.colorForCategory(category);
              return ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    MimeUtils.iconForCategory(category),
                    color: color,
                    size: 22,
                  ),
                ),
                title: _HighlightText(
                  text: item.name,
                  query: query,
                  style: textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  highlightColor: colorScheme.primaryContainer,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      File(item.path).parent.path,
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${FileSizeUtils.format(item.size)} · ${FileDateUtils.formatRelative(item.modifiedAt)}',
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                isThreeLine: true,
                onTap: () => FileOperations.openFile(context, item),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Texto con highlight ───────────────────────────────────────────────────────

class _HighlightText extends StatelessWidget {
  const _HighlightText({
    required this.text,
    required this.query,
    required this.style,
    required this.highlightColor,
  });

  final String text;
  final String query;
  final TextStyle style;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);

    final lower = text.toLowerCase();
    final qLower = query.toLowerCase();
    final spans = <TextSpan>[];
    int start = 0;

    while (start < text.length) {
      final idx = lower.indexOf(qLower, start);
      if (idx == -1) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (idx > start) spans.add(TextSpan(text: text.substring(start, idx)));
      spans.add(TextSpan(
        text: text.substring(idx, idx + query.length),
        style: style.copyWith(
          backgroundColor: highlightColor,
          fontWeight: FontWeight.w800,
        ),
      ));
      start = idx + query.length;
    }

    return Text.rich(
      TextSpan(children: spans, style: style),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
