import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/settings_repository.dart';

/// Pantalla de inicio de sesión con diseño premium
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onLoginSuccess});
  final VoidCallback onLoginSuccess;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _userController = TextEditingController();
  final _passController = TextEditingController();

  late AnimationController _bgController;
  late AnimationController _entryController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _logoScaleAnim;

  bool _obscurePass = true;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isFirstTime = true;

  @override
  void initState() {
    super.initState();

    // Animación de fondo rotando
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Animación de entrada
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    ));
    _logoScaleAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.elasticOut),
    );

    _entryController.forward();
    _checkFirstTime();
  }

  Future<void> _checkFirstTime() async {
    final hasCreds = await SettingsRepository.instance.hasCredentials();
    if (mounted) setState(() => _isFirstTime = !hasCreds);
  }

  @override
  void dispose() {
    _bgController.dispose();
    _entryController.dispose();
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _doLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Pequeña pausa para feedback visual
    await Future.delayed(const Duration(milliseconds: 600));

    final success = await SettingsRepository.instance.validateLogin(
      username: _userController.text.trim(),
      password: _passController.text,
    );

    if (!mounted) return;

    if (success) {
      widget.onLoginSuccess();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Usuario o contraseña incorrectos';
      });
      // Shake del formulario
      _entryController.reverse().then((_) => _entryController.forward());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1117)
          : colorScheme.surface,
      body: Stack(
        children: [
          // ── Fondo animado con círculos ──────────────────────────────────
          _AnimatedBackground(
            controller: _bgController,
            colorScheme: colorScheme,
            size: size,
          ),

          // ── Contenido principal ─────────────────────────────────────────
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.lg,
                ),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Logo ───────────────────────────────────────
                        Center(
                          child: ScaleTransition(
                            scale: _logoScaleAnim,
                            child: _LogoWidget(colorScheme: colorScheme),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // ── Título ─────────────────────────────────────
                        Center(
                          child: Text(
                            'FileVault',
                            style: textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: colorScheme.primary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Center(
                          child: Text(
                            _isFirstTime
                                ? 'Crea tu acceso personal'
                                : 'Bienvenido de vuelta',
                            style: textTheme.bodyLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Card glassmorphism ──────────────────────────
                        _GlassCard(
                          colorScheme: colorScheme,
                          isDark: isDark,
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Error message
                                if (_errorMessage != null) ...[
                                  _ErrorBanner(
                                    message: _errorMessage!,
                                    colorScheme: colorScheme,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],

                                // Usuario
                                _PremiumTextField(
                                  controller: _userController,
                                  label: 'Usuario',
                                  hint: 'tu_nombre',
                                  icon: Icons.person_outline_rounded,
                                  colorScheme: colorScheme,
                                  textInputAction: TextInputAction.next,
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Ingresa tu nombre de usuario';
                                    }
                                    if (v.trim().length < 3) {
                                      return 'Mínimo 3 caracteres';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: AppSpacing.md),

                                // Contraseña
                                _PremiumTextField(
                                  controller: _passController,
                                  label: 'Contraseña',
                                  hint: '••••••••',
                                  icon: Icons.lock_outline_rounded,
                                  colorScheme: colorScheme,
                                  obscureText: _obscurePass,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _doLogin(),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePass
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: colorScheme.onSurfaceVariant,
                                      size: 20,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePass = !_obscurePass,
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'Ingresa tu contraseña';
                                    }
                                    if (_isFirstTime && v.length < 6) {
                                      return 'Mínimo 6 caracteres';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                // Botón login
                                _LoginButton(
                                  isLoading: _isLoading,
                                  isFirstTime: _isFirstTime,
                                  colorScheme: colorScheme,
                                  onPressed: _isLoading ? null : _doLogin,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // Hint para primer uso
                        if (_isFirstTime)
                          Center(
                            child: Text(
                              'Primera vez? Elige tus credenciales para\nproteger el acceso a la app.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Logo Widget ──────────────────────────────────────────────────────────────

class _LogoWidget extends StatelessWidget {
  const _LogoWidget({required this.colorScheme});
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.35),
            blurRadius: 32,
            spreadRadius: 2,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Image.asset(
          'logo/logo.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colorScheme.primary, colorScheme.tertiary],
              ),
            ),
            child: const Icon(
              Icons.folder_special_rounded,
              size: 56,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Fondo Animado ────────────────────────────────────────────────────────────

class _AnimatedBackground extends StatelessWidget {
  const _AnimatedBackground({
    required this.controller,
    required this.colorScheme,
    required this.size,
  });

  final AnimationController controller;
  final ColorScheme colorScheme;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomPaint(
          size: size,
          painter: _BgPainter(
            progress: controller.value,
            primary: colorScheme.primary,
            tertiary: colorScheme.tertiary,
            secondary: colorScheme.secondary,
          ),
        );
      },
    );
  }
}

class _BgPainter extends CustomPainter {
  const _BgPainter({
    required this.progress,
    required this.primary,
    required this.tertiary,
    required this.secondary,
  });

  final double progress;
  final Color primary;
  final Color tertiary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final angle = progress * 2 * math.pi;

    void drawBlob(
      Color color,
      double cx,
      double cy,
      double r,
      double phaseOffset,
    ) {
      final paint = Paint()
        ..color = color.withValues(alpha: 0.07)
        ..style = PaintingStyle.fill;
      final dx = math.cos(angle + phaseOffset) * size.width * 0.12;
      final dy = math.sin(angle + phaseOffset) * size.height * 0.08;
      canvas.drawCircle(
        Offset(cx * size.width + dx, cy * size.height + dy),
        r * size.shortestSide,
        paint,
      );
    }

    drawBlob(primary, 0.2, 0.15, 0.55, 0);
    drawBlob(tertiary, 0.85, 0.25, 0.45, math.pi * 0.7);
    drawBlob(secondary, 0.5, 0.85, 0.5, math.pi * 1.4);
    drawBlob(primary, 0.75, 0.7, 0.35, math.pi * 0.3);
  }

  @override
  bool shouldRepaint(_BgPainter old) => old.progress != progress;
}

// ─── Glass Card ───────────────────────────────────────────────────────────────

class _GlassCard extends StatelessWidget {
  const _GlassCard({
    required this.colorScheme,
    required this.isDark,
    required this.child,
  });

  final ColorScheme colorScheme;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainer.withValues(alpha: 0.75)
            : colorScheme.surfaceContainerLowest.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ─── Premium TextField ────────────────────────────────────────────────────────

class _PremiumTextField extends StatelessWidget {
  const _PremiumTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.colorScheme,
    this.obscureText = false,
    this.suffixIcon,
    this.textInputAction,
    this.onFieldSubmitted,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final ColorScheme colorScheme;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20, color: colorScheme.primary),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainer.withValues(alpha: 0.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
    );
  }
}

// ─── Login Button ─────────────────────────────────────────────────────────────

class _LoginButton extends StatelessWidget {
  const _LoginButton({
    required this.isLoading,
    required this.isFirstTime,
    required this.colorScheme,
    required this.onPressed,
  });

  final bool isLoading;
  final bool isFirstTime;
  final ColorScheme colorScheme;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: isLoading
              ? const SizedBox(
                  key: ValueKey('loading'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isFirstTime
                          ? Icons.person_add_rounded
                          : Icons.login_rounded,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      isFirstTime ? 'Crear cuenta y entrar' : 'Iniciar sesión',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─── Error Banner ─────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.colorScheme,
  });

  final String message;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: colorScheme.onErrorContainer,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
