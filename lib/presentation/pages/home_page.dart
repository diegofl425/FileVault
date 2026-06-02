import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/file_size_utils.dart';
import '../../core/utils/mime_utils.dart';
import '../router/app_router.dart';
import '../widgets/category_card.dart';
import '../widgets/favorites_drawer.dart';
import '../../domain/entities/file_item.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/services/file_index_service.dart';
import '../blocs/recent_files_cubit.dart';
import '../blocs/favorites_cubit.dart';
import 'file_operations.dart';
import '../../data/repositories/settings_repository.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  Map<String, Map<String, int>> _stats = {};
  bool _isLoading = true;

  String _username = '';

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final name = await SettingsRepository.instance.getStoredUsername();
    if (mounted) setState(() => _username = name);
  }

  Future<void> _loadData() async {
    final stats = await FileIndexService.instance.getStorageStats();

    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: const FavoritesDrawer(),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ─── AppBar con logo, búsqueda y cuenta ─────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: Row(
                  children: [
                    // Logo pequeño
                    Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsets.only(right: AppSpacing.sm),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'logo/logo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  colorScheme.primary,
                                  colorScheme.tertiary,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.folder_special_rounded,
                              size: 20,
                              color: colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Search bar
                    Expanded(
                      child: _SearchBar(
                        onTap: () => context.go(AppRouter.search),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // Avatar / menú de usuario
                    _UserAvatar(
                      username: _username,
                      colorScheme: colorScheme,
                      onLogout: () async {
                        await SettingsRepository.instance.logout();
                        if (context.mounted) context.go(AppRouter.login);
                      },
                    ),
                  ],
                ),
              ),
            ),



            // ─── Categorías principales 2×2 ─────────────────────────────
            SliverToBoxAdapter(
              child: _isLoading 
                  ? const SizedBox()
                  : _CategoriesSection(
                      stats: _stats,
                      onCategoryTap: (route) => context.push(route),
                    ),
            ),

            // ─── Favoritos ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: BlocBuilder<FavoritesCubit, FavoritesState>(
                builder: (context, state) {
                  return _FavoritesSection(favorites: state.favorites);
                },
              ),
            ),

            // ─── Archivos recientes ──────────────────────────────────────
            SliverToBoxAdapter(
              child: _isLoading 
                  ? const SizedBox() 
                  : BlocBuilder<RecentFilesCubit, RecentFilesState>(
                      builder: (context, state) {
                        return _RecentFilesSection(recentFiles: state.recentFiles);
                      },
                    ),
            ),



            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xl),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Barra de búsqueda ────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: colorScheme.onSurfaceVariant,
              size: 22,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Buscar en el dispositivo...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}


// ─── Sección de categorías 2×2 ────────────────────────────────────────────────

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({required this.stats, required this.onCategoryTap});
  final Map<String, Map<String, int>> stats;
  final void Function(String route) onCategoryTap;

  int getCount(String category) => stats[category]?['count'] ?? 0;

  List<_CategoryInfo> get _categories => [
    _CategoryInfo(
      label: 'Imágenes',
      icon: Icons.image_rounded,
      color: FileTypeColors.storageImages,
      fileCount: getCount('image'),
      route: '/images',
    ),
    _CategoryInfo(
      label: 'Videos',
      icon: Icons.video_file_rounded,
      color: FileTypeColors.storageVideos,
      fileCount: getCount('video'),
      route: '/videos',
    ),
    _CategoryInfo(
      label: 'Audio',
      icon: Icons.audio_file_rounded,
      color: FileTypeColors.storageAudio,
      fileCount: getCount('audio'),
      route: '/audio',
    ),
    _CategoryInfo(
      label: 'Documentos',
      icon: Icons.description_rounded,
      color: FileTypeColors.storageDocuments,
      fileCount: getCount('document'),
      route: '/documents',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Categorías',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: _categories.map((cat) {
              return CategoryCard(
                label: cat.label,
                icon: cat.icon,
                color: cat.color,
                fileCount: cat.fileCount,
                onTap: () => onCategoryTap(cat.route),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _CategoryInfo {
  const _CategoryInfo({
    required this.label,
    required this.icon,
    required this.color,
    required this.fileCount,
    required this.route,
  });
  final String label;
  final IconData icon;
  final Color color;
  final int fileCount;
  final String route;
}


// ─── Sección de archivos recientes ────────────────────────────────────────────

class _RecentFilesSection extends StatelessWidget {
  const _RecentFilesSection({required this.recentFiles});
  final List<FileItem> recentFiles;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (recentFiles.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recientes',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentFiles.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final file = recentFiles[index];
                final color = MimeUtils.colorForCategory(file.category);
                final icon = MimeUtils.iconForCategory(file.category);

                return GestureDetector(
                  onTap: () => FileOperations.openFile(context, file),
                  child: Container(
                    width: 90,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer,
                      borderRadius: AppRadius.cardRadius,
                    ),
                    child: Column(
                      children: [
                        // Miniatura / ícono
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(AppRadius.md),
                              ),
                            ),
                            child: Icon(icon, color: color, size: 28),
                          ),
                        ),
                        // Nombre y tiempo
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.name,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                FileDateUtils.formatRelative(file.modifiedAt),
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 9,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


// ─── Sección de Favoritos ───────────────────────────────────────────────────

class _FavoritesSection extends StatelessWidget {
  const _FavoritesSection({required this.favorites});
  final List<FavoriteItem> favorites;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (favorites.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Favoritos',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: favorites.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final fav = favorites[index];
                final isFolder = !fav.name.contains('.') || fav.path.endsWith('/');
                final icon = isFolder ? Icons.folder_rounded : Icons.insert_drive_file_rounded;
                final color = isFolder ? Colors.amber : colorScheme.primary;

                return GestureDetector(
                  onTap: () {
                    if (isFolder) {
                      context.push('${AppRouter.files}?path=${Uri.encodeComponent(fav.path)}');
                    } else {
                      final ext = fav.name.split('.').last;
                      final fakeFile = FileItem(
                        name: fav.name,
                        path: fav.path,
                        isDirectory: false,
                        size: 0,
                        modifiedAt: DateTime.now(),
                        createdAt: DateTime.now(),
                        extension: ext,
                        mimeType: MimeUtils.mimeFromExtension(ext),
                      );
                      FileOperations.openFile(context, fakeFile);
                    }
                  },
                  child: Container(
                    width: 90,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer,
                      borderRadius: AppRadius.cardRadius,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: color, size: 28),
                        const SizedBox(height: AppSpacing.xs),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                          child: Text(
                            fav.name,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Avatar de Usuario ────────────────────────────────────────────────────────

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({
    required this.username,
    required this.colorScheme,
    required this.onLogout,
  });

  final String username;
  final ColorScheme colorScheme;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final initial =
        username.isNotEmpty ? username[0].toUpperCase() : 'U';

    return PopupMenuButton<String>(
      tooltip: 'Cuenta',
      offset: const Offset(0, 48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      onSelected: (value) {
        if (value == 'logout') onLogout();
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                username.isEmpty ? 'Usuario' : username,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                'Cuenta local',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(
                Icons.logout_rounded,
                size: 18,
                color: colorScheme.error,
              ),
              const SizedBox(width: 8),
              Text(
                'Cerrar sesión',
                style: TextStyle(color: colorScheme.error),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          shape: BoxShape.circle,
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            initial,
            style: TextStyle(
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}
