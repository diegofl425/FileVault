import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/file_size_utils.dart';
import '../../core/utils/mime_utils.dart';
import '../../domain/entities/file_item.dart';
import '../../data/services/file_index_service.dart';
import '../blocs/favorites_cubit.dart';
import 'image_viewer_page.dart';
import 'video_player_page.dart';
import 'audio_player_page.dart';
import 'package:open_filex/open_filex.dart';

// ─── Pantalla de Imágenes ──────────────────────────────────────────────────────

class ImagesPage extends StatefulWidget {
  const ImagesPage({super.key});

  @override
  State<ImagesPage> createState() => _ImagesPageState();
}

class _ImagesPageState extends State<ImagesPage> {
  List<FileItem> _images = [];
  bool _loading = true;
  final Map<String, List<FileItem>> _grouped = {};

  static const _extensions = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'heic'};
  static const _basePath = '/storage/emulated/0';

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    final indexedFiles = await FileIndexService.instance.searchIndex('', category: 'image');
    final images = indexedFiles.map((idx) => FileItem(
      name: idx.name,
      path: idx.path,
      isDirectory: idx.isDirectory,
      size: idx.size,
      modifiedAt: idx.modifiedAt,
      createdAt: idx.modifiedAt,
      extension: idx.extension,
      mimeType: MimeUtils.mimeFromExtension(idx.extension),
    )).toList();

    images.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));

    // Agrupar por fecha
    _grouped.clear();
    for (final img in images) {
      final key = _dateGroupKey(img.modifiedAt);
      _grouped.putIfAbsent(key, () => []).add(img);
    }

    if (mounted) setState(() { _images = images; _loading = false; });
  }

  String _dateGroupKey(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'Hoy';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day) {
      return 'Ayer';
    }
    final weekAgo = now.subtract(const Duration(days: 7));
    if (dt.isAfter(weekAgo)) return 'Esta semana';
    return '${_monthName(dt.month)} ${dt.year}';
  }

  String _monthName(int m) => const [
        '', 'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
        'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
      ][m];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Imágenes (${_images.length})'),
        backgroundColor: colorScheme.surface,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _images.isEmpty
              ? const _EmptyCategory(
                  icon: Icons.image_not_supported_rounded,
                  label: 'No hay imágenes',
                )
              : CustomScrollView(
                  slivers: _grouped.entries.map((entry) {
                    return SliverMainAxisGroup(slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            entry.key,
                            style: textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) {
                              final img = entry.value[i];
                              final globalIdx = _images.indexOf(img);
                              return AnimationConfiguration.staggeredGrid(
                                position: i,
                                columnCount: 3,
                                duration: const Duration(milliseconds: 300),
                                child: ScaleAnimation(
                                  child: FadeInAnimation(
                                    child: GestureDetector(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ImageViewerPage(
                                            images: _images,
                                            initialIndex: globalIdx,
                                          ),
                                        ),
                                      ),
                                      child: Hero(
                                        tag: img.path,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.file(
                                            File(img.path),
                                            fit: BoxFit.cover,
                                            cacheWidth: 200,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                              color: colorScheme
                                                  .surfaceContainerHighest,
                                              child: Icon(
                                                Icons.broken_image_rounded,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            childCount: entry.value.length,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                        ),
                      ),
                    ]);
                  }).toList(),
                ),
    );
  }
}

// ─── Pantalla de Videos ────────────────────────────────────────────────────────

class VideosPage extends StatefulWidget {
  const VideosPage({super.key});

  @override
  State<VideosPage> createState() => _VideosPageState();
}

class _VideosPageState extends State<VideosPage> {
  List<FileItem> _videos = [];
  bool _loading = true;

  static const _extensions = {'mp4', 'mkv', 'avi', 'mov', 'webm', '3gp'};
  static const _basePath = '/storage/emulated/0';

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    final indexedFiles = await FileIndexService.instance.searchIndex('', category: 'video');
    final videos = indexedFiles.map((idx) => FileItem(
      name: idx.name,
      path: idx.path,
      isDirectory: idx.isDirectory,
      size: idx.size,
      modifiedAt: idx.modifiedAt,
      createdAt: idx.modifiedAt,
      extension: idx.extension,
      mimeType: MimeUtils.mimeFromExtension(idx.extension),
    )).toList();
    videos.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    if (mounted) setState(() { _videos = videos; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = MimeUtils.colorForCategory(FileCategory.video);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Videos (${_videos.length})'),
        backgroundColor: colorScheme.surface,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _videos.isEmpty
              ? const _EmptyCategory(
                  icon: Icons.videocam_off_rounded,
                  label: 'No hay videos',
                )
              : AnimationLimiter(
                  child: ListView.builder(
                    itemCount: _videos.length,
                    itemBuilder: (ctx, i) {
                      final video = _videos[i];
                      return AnimationConfiguration.staggeredList(
                        position: i,
                        duration: const Duration(milliseconds: 300),
                        child: SlideAnimation(
                          horizontalOffset: 30,
                          child: FadeInAnimation(
                            child: ListTile(
                              leading: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.play_circle_rounded,
                                  color: color,
                                  size: 28,
                                ),
                              ),
                              title: Text(
                                video.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${FileSizeUtils.format(video.size)} · ${FileDateUtils.formatRelative(video.modifiedAt)}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => VideoPlayerPage(file: video),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

// ─── Pantalla de Audio ─────────────────────────────────────────────────────────

class AudioPage extends StatefulWidget {
  const AudioPage({super.key});

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  List<FileItem> _tracks = [];
  bool _loading = true;

  static const _extensions = {'mp3', 'wav', 'aac', 'flac', 'ogg', 'm4a', 'wma'};
  static const _basePath = '/storage/emulated/0';

  @override
  void initState() {
    super.initState();
    _loadAudio();
  }

  Future<void> _loadAudio() async {
    final indexedFiles = await FileIndexService.instance.searchIndex('', category: 'audio');
    final tracks = indexedFiles.map((idx) => FileItem(
      name: idx.name,
      path: idx.path,
      isDirectory: idx.isDirectory,
      size: idx.size,
      modifiedAt: idx.modifiedAt,
      createdAt: idx.modifiedAt,
      extension: idx.extension,
      mimeType: MimeUtils.mimeFromExtension(idx.extension),
    )).toList();
    tracks.sort((a, b) => a.name.compareTo(b.name));
    if (mounted) setState(() { _tracks = tracks; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = MimeUtils.colorForCategory(FileCategory.audio);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Audio (${_tracks.length})'),
        backgroundColor: colorScheme.surface,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tracks.isEmpty
              ? const _EmptyCategory(
                  icon: Icons.music_off_rounded,
                  label: 'No hay archivos de audio',
                )
              : AnimationLimiter(
                  child: ListView.builder(
                    itemCount: _tracks.length,
                    itemBuilder: (ctx, i) {
                      final track = _tracks[i];
                      return AnimationConfiguration.staggeredList(
                        position: i,
                        duration: const Duration(milliseconds: 300),
                        child: SlideAnimation(
                          horizontalOffset: 30,
                          child: FadeInAnimation(
                            child: ListTile(
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.music_note_rounded, color: color, size: 22),
                              ),
                              title: Text(
                                track.name.replaceAll('.${track.extension}', ''),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                track.extension.toUpperCase(),
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              trailing: Text(
                                FileSizeUtils.format(track.size),
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AudioPlayerPage(
                                    tracks: _tracks,
                                    initialIndex: i,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

// ─── Pantalla de Documentos ────────────────────────────────────────────────────

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final Map<String, List<FileItem>> _byType = {};
  bool _loading = true;

  static const _extensions = {
    'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv', 'odt',
  };
  static const _basePath = '/storage/emulated/0';

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    final indexedFiles = await FileIndexService.instance.searchIndex('', category: 'document');
    final docs = indexedFiles.map((idx) => FileItem(
      name: idx.name,
      path: idx.path,
      isDirectory: idx.isDirectory,
      size: idx.size,
      modifiedAt: idx.modifiedAt,
      createdAt: idx.modifiedAt,
      extension: idx.extension,
      mimeType: MimeUtils.mimeFromExtension(idx.extension),
    )).toList();

    _byType.clear();
    for (final doc in docs) {
      final typeLabel = _typeLabel(doc.extension);
      _byType.putIfAbsent(typeLabel, () => []).add(doc);
    }
    for (final list in _byType.values) {
      list.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    }

    if (mounted) setState(() => _loading = false);
  }

  String _typeLabel(String ext) => switch (ext) {
        'pdf' => 'PDF',
        'doc' || 'docx' || 'odt' => 'Word / Texto',
        'xls' || 'xlsx' || 'csv' => 'Hojas de cálculo',
        'ppt' || 'pptx' => 'Presentaciones',
        _ => 'Otros',
      };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final totalCount = _byType.values.fold(0, (s, l) => s + l.length);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Documentos ($totalCount)'),
        backgroundColor: colorScheme.surface,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _byType.isEmpty
              ? const _EmptyCategory(
                  icon: Icons.folder_open_rounded,
                  label: 'No hay documentos',
                )
              : ListView(
                  children: _byType.entries.map((entry) {
                    final color = _colorForType(entry.key);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _iconForType(entry.key),
                                color: color,
                                size: 18,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                entry.key,
                                style: textTheme.labelLarge?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                '(${entry.value.length})',
                                style: textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...entry.value.map((doc) => _DocumentTile(
                              file: doc,
                              color: color,
                            )),
                        const Divider(height: 1),
                      ],
                    );
                  }).toList(),
                ),
    );
  }

  Color _colorForType(String type) => switch (type) {
        'PDF' => const Color(0xFFE53935),
        'Word / Texto' => const Color(0xFF1565C0),
        'Hojas de cálculo' => const Color(0xFF2E7D32),
        'Presentaciones' => const Color(0xFFEF6C00),
        _ => const Color(0xFF455A64),
      };

  IconData _iconForType(String type) => switch (type) {
        'PDF' => Icons.picture_as_pdf_rounded,
        'Word / Texto' => Icons.description_rounded,
        'Hojas de cálculo' => Icons.table_chart_rounded,
        'Presentaciones' => Icons.slideshow_rounded,
        _ => Icons.insert_drive_file_rounded,
      };
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.file, required this.color});
  final FileItem file;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            file.extension.toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
          ),
        ),
      ),
      title: Text(
        file.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodyMedium,
      ),
      subtitle: Text(
        '${FileSizeUtils.format(file.size)} · ${FileDateUtils.formatRelative(file.modifiedAt)}',
        style: textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.star_border_rounded),
        onPressed: () {
          context.read<FavoritesCubit>().addFavorite(file.name, file.path);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Añadido a favoritos'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
      onTap: () async {
        await OpenFilexHelper.open(context, file);
      },
    );
  }
}

// ─── Pantalla de Descargas ─────────────────────────────────────────────────────

class DownloadsPage extends StatefulWidget {
  const DownloadsPage({super.key});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  List<FileItem> _downloads = [];
  bool _loading = true;

  static const _downloadsPath = '/storage/emulated/0/Download';

  @override
  void initState() {
    super.initState();
    _loadDownloads();
  }

  Future<void> _loadDownloads() async {
    final items = <FileItem>[];
    try {
      final dir = Directory(_downloadsPath);
      await for (final entity in dir.list(followLinks: false)) {
        final name = entity.path.split('/').last;
        if (name.startsWith('.')) continue;
        final stat = entity.statSync();
        final isDir = entity is Directory;
        final ext = isDir ? '' : name.split('.').last.toLowerCase();
        items.add(FileItem(
          name: name,
          path: entity.path,
          isDirectory: isDir,
          size: isDir ? 0 : stat.size,
          modifiedAt: stat.modified,
          createdAt: stat.changed,
          extension: ext,
        ));
      }
    } catch (_) {}
    items.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    if (mounted) setState(() { _downloads = items; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Descargas (${_downloads.length})'),
        backgroundColor: colorScheme.surface,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () { setState(() => _loading = true); _loadDownloads(); },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _downloads.isEmpty
              ? const _EmptyCategory(
                  icon: Icons.download_done_rounded,
                  label: 'No hay descargas',
                )
              : AnimationLimiter(
                  child: ListView.builder(
                    itemCount: _downloads.length,
                    itemBuilder: (ctx, i) {
                      final item = _downloads[i];
                      final category = item.category;
                      final color = MimeUtils.colorForCategory(category);
                      return AnimationConfiguration.staggeredList(
                        position: i,
                        duration: const Duration(milliseconds: 300),
                        child: SlideAnimation(
                          horizontalOffset: 30,
                          child: FadeInAnimation(
                            child: ListTile(
                              leading: Container(
                                width: 44,
                                height: 44,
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
                              title: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                item.isDirectory
                                    ? 'Carpeta'
                                    : '${FileSizeUtils.format(item.size)} · ${FileDateUtils.formatRelative(item.modifiedAt)}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              onTap: () async {
                                if (!item.isDirectory) {
                                  await OpenFilexHelper.open(context, item);
                                }
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

// ─── Widget de estado vacío ────────────────────────────────────────────────────

class _EmptyCategory extends StatelessWidget {
  const _EmptyCategory({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 72,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper estático para abrir archivos evitando import circular
class OpenFilexHelper {
  static Future<void> open(BuildContext context, FileItem file) async {
    try {
      // ignore: depend_on_referenced_packages
      final result = await _openFile(file.path);
      if (result != 'done' && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se encontró app para abrir .${file.extension}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {}
  }

  static Future<String> _openFile(String path) async {
    // Delega a OpenFilex sin crear dependencia circular
    final result = await _callOpenFilex(path);
    return result;
  }

  static Future<String> _callOpenFilex(String path) async {
    try {
      final result = await OpenFilex.open(path);
      return result.type == ResultType.done ? 'done' : 'error';
    } catch (_) {
      return 'error';
    }
  }
}
