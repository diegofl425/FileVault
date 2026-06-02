import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../blocs/favorites_cubit.dart';
import '../router/app_router.dart';

/// Panel deslizable desde el borde izquierdo con favoritos
class FavoritesDrawer extends StatelessWidget {
  const FavoritesDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Drawer(
      backgroundColor: colorScheme.surface,
      child: BlocBuilder<FavoritesCubit, FavoritesState>(
        builder: (context, state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primaryContainer,
                      colorScheme.secondaryContainer,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.folder_special_rounded,
                      size: 40,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const Spacer(),
                    Text(
                      'FileVault',
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Acceso rápido',
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer
                            .withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),

              // Secciones principales
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  'Almacenamiento',
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.phone_android_rounded),
                title: const Text('Almacenamiento interno'),
                onTap: () {
                  Navigator.pop(context);
                  context.go('${AppRouter.files}?path=/storage/emulated/0');
                },
              ),
              ListTile(
                leading: const Icon(Icons.sd_card_rounded),
                title: const Text('Tarjeta SD'),
                subtitle: const Text('Si está disponible'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToSD(context);
                },
              ),

              const Divider(),

              // Carpetas favoritas
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Favoritos',
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (state.favorites.isNotEmpty)
                      TextButton(
                        onPressed: () => _showReorderDialog(context, state),
                        child: const Text('Ordenar'),
                      ),
                  ],
                ),
              ),
              if (state.favorites.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    'Toca ⭐ en cualquier carpeta para añadir',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                Expanded(
                  child: ReorderableListView.builder(
                    itemCount: state.favorites.length,
                    onReorder: (oldIndex, newIndex) {
                      context
                          .read<FavoritesCubit>()
                          .reorder(oldIndex, newIndex);
                    },
                    itemBuilder: (ctx, i) {
                      final fav = state.favorites[i];
                      return ListTile(
                        key: ValueKey(fav.path),
                        leading: const Icon(Icons.star_rounded,
                            color: Colors.amber),
                        title: Text(
                          fav.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          fav.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.star_rounded,
                            color: colorScheme.primary,
                            size: 18,
                          ),
                          onPressed: () => context
                              .read<FavoritesCubit>()
                              .removeFavorite(fav.path),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          context.go(
                              '${AppRouter.files}?path=${fav.path}');
                        },
                      );
                    },
                  ),
                ),


            ],
          );
        },
      ),
    );
  }

  void _navigateToSD(BuildContext context) async {
    final sdPath = await _findSdCard();
    if (context.mounted) {
      if (sdPath != null) {
        context.go('${AppRouter.files}?path=$sdPath');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se detectó tarjeta SD'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<String?> _findSdCard() async {
    // En Android, la SD suele estar en /storage/<uuid>/
    try {
      final storageDir = Directory('/storage');
      await for (final entity in storageDir.list()) {
        final name = entity.path.split('/').last;
        if (name != 'emulated' && name != 'self' && entity is Directory) {
          return entity.path;
        }
      }
    } catch (_) {}
    return null;
  }

  void _showReorderDialog(BuildContext context, FavoritesState state) {
    // El ReorderableListView ya dentro del drawer maneja esto
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Arrastra las carpetas para reordenarlas'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
