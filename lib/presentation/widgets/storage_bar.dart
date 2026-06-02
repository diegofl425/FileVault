import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/file_size_utils.dart';

/// Barra de almacenamiento segmentada por categoría con animación
class StorageBar extends StatefulWidget {
  const StorageBar({
    super.key,
    required this.totalBytes,
    required this.usedBytes,
    required this.freeBytes,
    this.imagesBytes = 0,
    this.videosBytes = 0,
    this.audioBytes = 0,
    this.documentsBytes = 0,
    this.otherBytes = 0,
    this.animate = true,
  });

  final int totalBytes;
  final int usedBytes;
  final int freeBytes;
  final int imagesBytes;
  final int videosBytes;
  final int audioBytes;
  final int documentsBytes;
  final int otherBytes;
  final bool animate;

  @override
  State<StorageBar> createState() => _StorageBarState();
}

class _StorageBarState extends State<StorageBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    if (widget.animate) {
      Future.delayed(
        const Duration(milliseconds: 300),
        () {
          if (mounted) _controller.forward();
        },
      );
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final total = widget.totalBytes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título y resumen
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Almacenamiento',
              style: textTheme.titleMedium,
            ),
            Text(
              '${FileSizeUtils.format(widget.usedBytes)} '
              'de ${FileSizeUtils.format(total)}',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        // Barra segmentada animada
        AnimatedBuilder(
          animation: _animation,
          builder: (context, _) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 12,
                child: CustomPaint(
                  painter: _StorageBarPainter(
                    animValue: _animation.value,
                    total: total,
                    segments: [
                      _Segment(widget.imagesBytes, FileTypeColors.storageImages),
                      _Segment(widget.videosBytes, FileTypeColors.storageVideos),
                      _Segment(widget.audioBytes, FileTypeColors.storageAudio),
                      _Segment(
                          widget.documentsBytes, FileTypeColors.storageDocuments),
                      _Segment(widget.otherBytes, FileTypeColors.storageOther),
                    ],
                    freeColor: colorScheme.surfaceContainerHighest,
                  ),
                  size: const Size.fromHeight(12),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),

        // Leyenda
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            _LegendItem(
              color: FileTypeColors.storageImages,
              label: 'Imágenes',
              bytes: widget.imagesBytes,
            ),
            _LegendItem(
              color: FileTypeColors.storageVideos,
              label: 'Videos',
              bytes: widget.videosBytes,
            ),
            _LegendItem(
              color: FileTypeColors.storageAudio,
              label: 'Audio',
              bytes: widget.audioBytes,
            ),
            _LegendItem(
              color: FileTypeColors.storageDocuments,
              label: 'Documentos',
              bytes: widget.documentsBytes,
            ),
            _LegendItem(
              color: FileTypeColors.storageOther,
              label: 'Otros',
              bytes: widget.otherBytes,
            ),
            _LegendItem(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              label: 'Libre',
              bytes: widget.freeBytes,
              outlined: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.bytes,
    this.outlined = false,
  });

  final Color color;
  final String label;
  final int bytes;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            border: outlined
                ? Border.all(
                    color: colorScheme.outline,
                    width: 1.5,
                  )
                : null,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$label (${FileSizeUtils.format(bytes)})',
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Segment {
  const _Segment(this.bytes, this.color);
  final int bytes;
  final Color color;
}

class _StorageBarPainter extends CustomPainter {
  _StorageBarPainter({
    required this.animValue,
    required this.total,
    required this.segments,
    required this.freeColor,
  });

  final double animValue;
  final int total;
  final List<_Segment> segments;
  final Color freeColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (total == 0) return;

    double offsetX = 0;
    final paint = Paint()..style = PaintingStyle.fill;

    // Pintar cada segmento de categoría
    for (final segment in segments) {
      if (segment.bytes <= 0) continue;
      final fraction = (segment.bytes / total) * animValue;
      final width = size.width * fraction;
      paint.color = segment.color;
      canvas.drawRect(
        Rect.fromLTWH(offsetX, 0, width, size.height),
        paint,
      );
      offsetX += width;
    }

    // Pintar espacio libre
    final remaining = size.width - offsetX;
    if (remaining > 0) {
      paint.color = freeColor;
      canvas.drawRect(
        Rect.fromLTWH(offsetX, 0, remaining, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StorageBarPainter oldDelegate) =>
      oldDelegate.animValue != animValue;
}
