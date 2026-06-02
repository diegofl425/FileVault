import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/mime_utils.dart';
import '../../domain/entities/file_item.dart';

/// Página de audio con lista de pistas y reproductor integrado
class AudioPlayerPage extends StatefulWidget {
  const AudioPlayerPage({
    super.key,
    required this.tracks,
    required this.initialIndex,
  });

  final List<FileItem> tracks;
  final int initialIndex;

  @override
  State<AudioPlayerPage> createState() => _AudioPlayerPageState();
}

class _AudioPlayerPageState extends State<AudioPlayerPage> {
  final AudioPlayer _player = AudioPlayer();
  late int _currentIndex;
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _shuffle = false;
  bool _repeat = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
    _player.onPositionChanged.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _player.onDurationChanged.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });
    _player.onPlayerComplete.listen((_) => _playNext());

    _playTrack(_currentIndex);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _playTrack(int index) async {
    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
    });
    await _player.play(DeviceFileSource(widget.tracks[index].path));
  }

  void _playNext() {
    final next = _currentIndex + 1;
    if (next < widget.tracks.length) {
      _playTrack(next);
    } else if (_repeat) {
      _playTrack(0);
    }
  }

  void _playPrevious() {
    if (_position.inSeconds > 3) {
      _player.seek(Duration.zero);
      return;
    }
    final prev = _currentIndex - 1;
    if (prev >= 0) _playTrack(prev);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  FileItem get _currentTrack => widget.tracks[_currentIndex];
  bool get _isPlaying => _playerState == PlayerState.playing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = MimeUtils.colorForCategory(FileCategory.audio);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Reproductor de audio'),
        backgroundColor: colorScheme.surface,
      ),
      body: Column(
        children: [
          // ─── Portada y controles del reproductor ────────────────────────
          Container(
            margin: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: AppRadius.cardRadius,
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                // Portada / ícono
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 64,
                    color: color,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Nombre de la pista
                Text(
                  _currentTrack.name.replaceAll(
                    '.${_currentTrack.extension}',
                    '',
                  ),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${_currentIndex + 1} de ${widget.tracks.length}',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Barra de progreso
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    activeTrackColor: color,
                    thumbColor: color,
                  ),
                  child: Slider(
                    value: _position.inMilliseconds.toDouble(),
                    max: _duration.inMilliseconds
                        .toDouble()
                        .clamp(1, double.infinity),
                    onChanged: (val) {
                      _player.seek(Duration(milliseconds: val.toInt()));
                    },
                  ),
                ),

                // Tiempo
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(_position),
                        style: textTheme.labelSmall,
                      ),
                      Text(
                        _formatDuration(_duration),
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Controles
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Shuffle
                    IconButton(
                      icon: Icon(
                        Icons.shuffle_rounded,
                        color: _shuffle ? color : colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () =>
                          setState(() => _shuffle = !_shuffle),
                    ),
                    // Anterior
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded),
                      iconSize: 36,
                      onPressed: _currentIndex > 0 ? _playPrevious : null,
                    ),
                    // Play/Pause
                    Container(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                        iconSize: 36,
                        onPressed: () {
                          if (_isPlaying) {
                            _player.pause();
                          } else {
                            _player.resume();
                          }
                        },
                      ),
                    ),
                    // Siguiente
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded),
                      iconSize: 36,
                      onPressed:
                          _currentIndex < widget.tracks.length - 1
                              ? _playNext
                              : null,
                    ),
                    // Repetir
                    IconButton(
                      icon: Icon(
                        Icons.repeat_rounded,
                        color: _repeat ? color : colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () =>
                          setState(() => _repeat = !_repeat),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ─── Lista de pistas ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Lista de reproducción', style: textTheme.titleSmall),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: ListView.builder(
              itemCount: widget.tracks.length,
              itemBuilder: (context, index) {
                final track = widget.tracks[index];
                final isActive = index == _currentIndex;
                return ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isActive
                          ? color.withValues(alpha: 0.2)
                          : colorScheme.surfaceContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isActive && _isPlaying
                          ? Icons.volume_up_rounded
                          : Icons.music_note_rounded,
                      size: 18,
                      color: isActive ? color : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  title: Text(
                    track.name.replaceAll('.${track.extension}', ''),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isActive ? FontWeight.w700 : FontWeight.normal,
                      color: isActive ? color : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    track.extension.toUpperCase(),
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  onTap: () => _playTrack(index),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini-reproductor persistente que aparece en la parte inferior
class MiniAudioPlayer extends StatelessWidget {
  const MiniAudioPlayer({
    super.key,
    required this.trackName,
    required this.isPlaying,
    required this.onPlayPause,
    required this.onClose,
    required this.onTap,
  });

  final String trackName;
  final bool isPlaying;
  final VoidCallback onPlayPause;
  final VoidCallback onClose;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = MimeUtils.colorForCategory(FileCategory.audio);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          border: Border(
            top: BorderSide(
              color: colorScheme.outlineVariant,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            // Portada
            Container(
              width: 48,
              height: 48,
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.music_note_rounded, color: color, size: 24),
            ),
            // Nombre
            Expanded(
              child: Text(
                trackName,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Controles
            IconButton(
              icon: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: color,
              ),
              onPressed: onPlayPause,
            ),
            IconButton(
              icon: Icon(Icons.close_rounded, color: colorScheme.onSurfaceVariant),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
