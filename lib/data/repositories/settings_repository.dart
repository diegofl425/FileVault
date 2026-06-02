import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/file_item.dart';

/// Repositorio de preferencias persistentes de usuario
class SettingsRepository {
  SettingsRepository._();
  static final SettingsRepository instance = SettingsRepository._();

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ─── Apariencia ─────────────────────────────────────────────────────────────

  Future<ThemeMode> getThemeMode() async {
    final p = await _p;
    final value = p.getString('theme_mode') ?? 'system';
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final p = await _p;
    await p.setString('theme_mode', mode.name);
  }

  Future<bool> getUseDynamicColor() async {
    final p = await _p;
    return p.getBool('dynamic_color') ?? true;
  }

  Future<void> setUseDynamicColor(bool value) async {
    final p = await _p;
    await p.setBool('dynamic_color', value);
  }

  Future<bool> getDefaultGridView() async {
    final p = await _p;
    return p.getBool('default_grid_view') ?? false;
  }

  Future<void> setDefaultGridView(bool value) async {
    final p = await _p;
    await p.setBool('default_grid_view', value);
  }

  // ─── Archivos ───────────────────────────────────────────────────────────────

  Future<bool> getShowHiddenFiles() async {
    final p = await _p;
    return p.getBool('show_hidden_files') ?? false;
  }

  Future<void> setShowHiddenFiles(bool value) async {
    final p = await _p;
    await p.setBool('show_hidden_files', value);
  }

  Future<bool> getShowExtensions() async {
    final p = await _p;
    return p.getBool('show_extensions') ?? true;
  }

  Future<void> setShowExtensions(bool value) async {
    final p = await _p;
    await p.setBool('show_extensions', value);
  }

  Future<SortCriteria> getDefaultSort() async {
    final p = await _p;
    final value = p.getString('default_sort') ?? 'name';
    return SortCriteria.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SortCriteria.name,
    );
  }

  Future<void> setDefaultSort(SortCriteria criteria) async {
    final p = await _p;
    await p.setString('default_sort', criteria.name);
  }

  // ─── Operaciones ─────────────────────────────────────────────────────────────

  Future<bool> getConfirmDelete() async {
    final p = await _p;
    return p.getBool('confirm_delete') ?? true;
  }

  Future<void> setConfirmDelete(bool value) async {
    final p = await _p;
    await p.setBool('confirm_delete', value);
  }

  Future<bool> getUseTrash() async {
    final p = await _p;
    return p.getBool('use_trash') ?? true;
  }

  Future<void> setUseTrash(bool value) async {
    final p = await _p;
    await p.setBool('use_trash', value);
  }

  // ─── Onboarding ─────────────────────────────────────────────────────────────

  Future<bool> getOnboardingDone() async {
    final p = await _p;
    return p.getBool('onboarding_done') ?? false;
  }

  Future<void> setOnboardingDone() async {
    final p = await _p;
    await p.setBool('onboarding_done', true);
  }

  // ─── Caché de miniaturas ─────────────────────────────────────────────────────

  Future<int> getThumbnailCacheMaxMb() async {
    final p = await _p;
    return p.getInt('thumbnail_cache_mb') ?? 128;
  }

  Future<void> setThumbnailCacheMaxMb(int mb) async {
    final p = await _p;
    await p.setInt('thumbnail_cache_mb', mb);
  }

  // ─── Autenticación ───────────────────────────────────────────────────────────

  /// Guarda las credenciales del usuario. La contraseña se guarda en texto plano
  /// solo para uso local/demo. En producción usar un mecanismo seguro.
  Future<void> saveCredentials({
    required String username,
    required String password,
  }) async {
    final p = await _p;
    await p.setString('auth_username', username);
    await p.setString('auth_password', password);
  }

  /// Retorna true si existen credenciales registradas en el dispositivo.
  Future<bool> hasCredentials() async {
    final p = await _p;
    return p.containsKey('auth_username');
  }

  /// Valida usuario y contraseña contra las credenciales almacenadas.
  /// Si no hay credenciales previas, las crea y retorna true (primer inicio de sesión).
  Future<bool> validateLogin({
    required String username,
    required String password,
  }) async {
    final p = await _p;
    final hasCredsAlready = p.containsKey('auth_username');

    if (!hasCredsAlready) {
      // Primer login: crear cuenta
      await saveCredentials(username: username, password: password);
      await setLoggedIn(true);
      return true;
    }

    final storedUser = p.getString('auth_username') ?? '';
    final storedPass = p.getString('auth_password') ?? '';
    final valid = storedUser == username && storedPass == password;
    if (valid) await setLoggedIn(true);
    return valid;
  }

  Future<bool> isLoggedIn() async {
    final p = await _p;
    return p.getBool('is_logged_in') ?? false;
  }

  Future<void> setLoggedIn(bool value) async {
    final p = await _p;
    await p.setBool('is_logged_in', value);
  }

  Future<String> getStoredUsername() async {
    final p = await _p;
    return p.getString('auth_username') ?? '';
  }

  Future<void> logout() async {
    final p = await _p;
    await p.setBool('is_logged_in', false);
  }
}
