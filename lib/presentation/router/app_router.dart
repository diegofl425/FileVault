import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../pages/home_page.dart';
import '../pages/file_browser_page.dart';
import '../pages/search_page.dart';
import '../pages/category_pages.dart';
import '../pages/image_viewer_page.dart';
import '../pages/video_player_page.dart';
import '../pages/audio_player_page.dart';
import '../pages/pdf_viewer_page.dart';
import '../pages/text_viewer_page.dart';
import '../../domain/entities/file_item.dart';
import '../pages/onboarding_page.dart';
import '../pages/login_page.dart';

import '../widgets/app_shell.dart';

/// Configuración del router de la app con GoRouter
class AppRouter {
  AppRouter._();

  // Rutas base (tabs)
  static const String home = '/home';
  static const String files = '/files';
  static const String search = '/search';

  // Rutas de categorías (fuera del shell para pantalla completa)
  static const String images = '/images';
  static const String videos = '/videos';
  static const String audio = '/audio';
  static const String documents = '/documents';
  static const String downloads = '/downloads';
  static const String imageViewer = '/image-viewer';
  static const String videoPlayer = '/video-player';
  static const String audioPlayer = '/audio-player';
  static const String pdfViewer = '/pdf-viewer';
  static const String textViewer = '/text-viewer';

  static const String onboarding = '/onboarding';
  static const String login = '/login';

  static GoRouter createRouter({
    required bool isFirstLaunch,
    required bool isLoggedIn,
  }) {
    String initialLocation;
    if (isFirstLaunch) {
      initialLocation = onboarding;
    } else if (!isLoggedIn) {
      initialLocation = login;
    } else {
      initialLocation = home;
    }

    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: onboarding,
          name: 'onboarding',
          builder: (context, state) => OnboardingPage(
            onComplete: () {
              // Luego del onboarding, ir al login para que el usuario registre credenciales
              context.go(login);
            },
          ),
        ),

        GoRoute(
          path: login,
          name: 'login',
          builder: (context, state) => LoginPage(
            onLoginSuccess: () {
              context.go(home);
            },
          ),
        ),

      // ─── Shell con NavigationBar ──────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          // Tab 0: Inicio
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: home,
                name: 'home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          // Tab 1: Archivos
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: files,
                name: 'files',
                builder: (context, state) => FileBrowserPage(
                  directoryPath: state.uri.queryParameters['path'] ??
                      '/storage/emulated/0',
                ),
              ),
            ],
          ),
          // Tab 2: Buscar
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: search,
                name: 'search',
                builder: (context, state) => const SearchPage(),
              ),
            ],
          ),

        ],
      ),

      // ─── Pantallas de categorías (pantalla completa) ──────────────────
      GoRoute(
        path: images,
        name: 'images',
        builder: (context, state) => const ImagesPage(),
      ),
      GoRoute(
        path: videos,
        name: 'videos',
        builder: (context, state) => const VideosPage(),
      ),
      GoRoute(
        path: audio,
        name: 'audio',
        builder: (context, state) => const AudioPage(),
      ),
      GoRoute(
        path: documents,
        name: 'documents',
        builder: (context, state) => const DocumentsPage(),
      ),
      GoRoute(
        path: downloads,
        name: 'downloads',
        builder: (context, state) => const DownloadsPage(),
      ),

      // ─── Visor de imágenes ────────────────────────────────────────────
      GoRoute(
        path: imageViewer,
        name: 'image-viewer',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final images = (extra?['images'] as List<FileItem>?) ?? [];
          final index = (extra?['index'] as int?) ?? 0;
          return ImageViewerPage(images: images, initialIndex: index);
        },
      ),

      // ─── Reproductor de video ─────────────────────────────────────────
      GoRoute(
        path: videoPlayer,
        name: 'video-player',
        builder: (context, state) {
          final file = state.extra as FileItem;
          return VideoPlayerPage(file: file);
        },
      ),

      // ─── Reproductor de audio ─────────────────────────────────────────
      GoRoute(
        path: audioPlayer,
        name: 'audio-player',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final tracks = (extra?['tracks'] as List<FileItem>?) ?? [];
          final index = (extra?['index'] as int?) ?? 0;
          return AudioPlayerPage(tracks: tracks, initialIndex: index);
        },
      ),

      // ─── Visor de PDF ────────────────────────────────────────────────
      GoRoute(
        path: pdfViewer,
        name: 'pdf-viewer',
        builder: (context, state) {
          final file = state.extra as FileItem;
          return PdfViewerPage(file: file);
        },
      ),

      // ─── Visor de Texto ──────────────────────────────────────────────
      GoRoute(
        path: textViewer,
        name: 'text-viewer',
        builder: (context, state) {
          final file = state.extra as FileItem;
          return TextViewerPage(file: file);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Ruta no encontrada: ${state.uri}'),
      ),
    ),
  );
  }
}
