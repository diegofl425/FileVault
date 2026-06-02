import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/settings_repository.dart';

/// Pantalla de primer inicio — solicita permisos de almacenamiento
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  PermissionStatus _storageStatus = PermissionStatus.denied;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();
    _checkPermission();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    PermissionStatus status;
    if (Platform.isAndroid) {
      if (await _isAndroid11OrAbove()) {
        status = await Permission.manageExternalStorage.status;
      } else {
        status = await Permission.storage.status;
      }
    } else {
      status = PermissionStatus.granted;
    }
    if (mounted) setState(() => _storageStatus = status);
  }

  Future<bool> _isAndroid11OrAbove() async {
    // En Android 11+ (API 30+) se necesita MANAGE_EXTERNAL_STORAGE
    try {
      return true; // Para simplificar; en producción usar device_info_plus
    } catch (_) {
      return false;
    }
  }

  Future<void> _requestPermission() async {
    setState(() => _checking = true);

    PermissionStatus status;
    if (await _isAndroid11OrAbove()) {
      status = await Permission.manageExternalStorage.request();
    } else {
      status = await Permission.storage.request();
    }

    setState(() {
      _storageStatus = status;
      _checking = false;
    });

    if (status.isGranted) {
      await SettingsRepository.instance.setOnboardingDone();
      if (mounted) widget.onComplete();
    }
  }

  Future<void> _openSettings() async {
    await openAppSettings();
  }

  bool get _isGranted => _storageStatus.isGranted;
  bool get _isPermanentlyDenied => _storageStatus.isPermanentlyDenied;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo de la app
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withValues(alpha: 0.3),
                          blurRadius: 24,
                          spreadRadius: 4,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Image.asset(
                        'logo/logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                colorScheme.primary,
                                colorScheme.tertiary,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: const Icon(
                            Icons.folder_special_rounded,
                            size: 64,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Título
                  Text(
                    'FileVault',
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Tu gestor de archivos moderno',
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Card de permisos
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.folder_open_rounded,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                'Acceso al almacenamiento',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'FileVault necesita acceso al almacenamiento para '
                            'explorar, organizar y gestionar tus archivos. '
                            'Nunca enviamos tus archivos a internet.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          // Lista de características
                          ...[
                            (Icons.explore_rounded, 'Explorar todos tus archivos'),
                            (Icons.image_rounded, 'Ver fotos y videos'),
                            (Icons.search_rounded, 'Buscar rápidamente'),
                            (Icons.drive_file_move_rounded,
                                'Copiar, mover y organizar'),
                          ].map((item) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.$1,
                                      size: 18,
                                      color: colorScheme.secondary,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      item.$2,
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Botón principal
                  if (_isGranted)
                    FilledButton.icon(
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text('Permiso concedido — Continuar'),
                      onPressed: () async {
                        await SettingsRepository.instance.setOnboardingDone();
                        if (context.mounted) widget.onComplete();
                      },
                    )
                  else if (_isPermanentlyDenied)
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_rounded,
                                color: colorScheme.onErrorContainer,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'El permiso fue denegado permanentemente. '
                                  'Ve a Ajustes para habilitarlo.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton.icon(
                          icon: const Icon(Icons.settings_rounded),
                          label: const Text('Abrir ajustes del sistema'),
                          onPressed: _openSettings,
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: _checking
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.lock_open_rounded),
                        label: Text(
                          _checking ? 'Solicitando...' : 'Conceder acceso',
                        ),
                        onPressed: _checking ? null : _requestPermission,
                      ),
                    ),

                  if (!_isGranted && !_isPermanentlyDenied) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: () async {
                        await SettingsRepository.instance.setOnboardingDone();
                        if (context.mounted) widget.onComplete();
                      },
                      child: const Text('Omitir por ahora'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
