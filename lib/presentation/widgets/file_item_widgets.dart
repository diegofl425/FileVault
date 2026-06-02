import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/mime_utils.dart';
import '../../core/utils/file_size_utils.dart';
import '../../domain/entities/file_item.dart';

/// Ítem de archivo en modo lista
class FileListItem extends StatelessWidget {
  const FileListItem({
    super.key,
    required this.item,
    required this.onTap,
    required this.onLongPress,
    required this.onMenuTap,
    this.isSelected = false,
  });

  final FileItem item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMenuTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final category = item.category;
    final color = MimeUtils.colorForCategory(category);

    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        color: isSelected
            ? colorScheme.primaryContainer.withValues(alpha: 0.4)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppRadius.cardRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                // Checkbox de selección animado
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim,
                    child: child,
                  ),
                  child: isSelected
                      ? Container(
                          key: const ValueKey('checked'),
                          width: 40,
                          height: 40,
                          margin: const EdgeInsets.only(right: AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.check,
                            color: colorScheme.onPrimary,
                            size: 20,
                          ),
                        )
                      : _FileIcon(
                          key: const ValueKey('icon'),
                          item: item,
                          color: color,
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                // Nombre, tamaño y fecha
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (!item.isDirectory) ...[
                            Text(
                              FileSizeUtils.format(item.size),
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              ' · ',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          Text(
                            FileDateUtils.formatRelative(item.modifiedAt),
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Botón de menú contextual
                if (!isSelected)
                  IconButton(
                    icon: const Icon(Icons.more_vert),
                    iconSize: 20,
                    color: colorScheme.onSurfaceVariant,
                    onPressed: onMenuTap,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícono del archivo (carpeta o tipo específico)
class _FileIcon extends StatelessWidget {
  const _FileIcon({super.key, required this.item, required this.color});

  final FileItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      margin: const EdgeInsets.only(right: AppSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        MimeUtils.iconForCategory(item.category),
        color: color,
        size: 22,
      ),
    );
  }
}

/// Ítem de archivo en modo cuadrícula
class FileGridItem extends StatelessWidget {
  const FileGridItem({
    super.key,
    required this.item,
    required this.onTap,
    required this.onLongPress,
    this.isSelected = false,
  });

  final FileItem item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final category = item.category;
    final color = MimeUtils.colorForCategory(category);

    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primaryContainer.withValues(alpha: 0.5)
                : colorScheme.surfaceContainer,
            borderRadius: AppRadius.cardRadius,
            border: isSelected
                ? Border.all(color: colorScheme.primary, width: 2)
                : null,
          ),
          child: Stack(
            children: [
              // Contenido
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Ícono o miniatura
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          MimeUtils.iconForCategory(category),
                          color: color,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Nombre
                    Text(
                      item.name,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              // Indicador de selección
              if (isSelected)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check,
                      color: colorScheme.onPrimary,
                      size: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
