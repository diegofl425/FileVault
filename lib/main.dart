import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_theme.dart';
import 'presentation/router/app_router.dart';
import 'presentation/blocs/app_cubits.dart';
import 'presentation/blocs/favorites_cubit.dart';
import 'presentation/blocs/file_browser_bloc.dart';
import 'presentation/blocs/recent_files_cubit.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/file_index_service.dart';
import 'data/repositories/file_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configuración de la barra de sistema (transparente)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final isFirstLaunch = !(await SettingsRepository.instance.getOnboardingDone());
  final isLoggedIn = await SettingsRepository.instance.isLoggedIn();

  final router = AppRouter.createRouter(
    isFirstLaunch: isFirstLaunch,
    isLoggedIn: isLoggedIn,
  );

  // Si ya hizo el onboarding, iniciar la indexación en segundo plano
  if (!isFirstLaunch) {
    FileIndexService.instance.buildIndex();
  }

  runApp(FileVaultApp(router: router));
}

class FileVaultApp extends StatelessWidget {
  const FileVaultApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SelectionCubit()),
        BlocProvider(create: (_) => ClipboardCubit()),
        BlocProvider(create: (_) => FavoritesCubit()),
        BlocProvider(create: (_) => RecentFilesCubit()),
        BlocProvider(create: (_) => FileBrowserBloc(fileRepository: FileRepository())),
      ],
      child: DynamicColorBuilder(
        builder: (lightDynamic, darkDynamic) {
          // Armonizar colores dinámicos con la paleta de la app
          ColorScheme? lightColorScheme;
          ColorScheme? darkColorScheme;

          if (lightDynamic != null && darkDynamic != null) {
            lightColorScheme = lightDynamic.harmonized();
            darkColorScheme = darkDynamic.harmonized();
          }

          return MaterialApp.router(
            title: 'FileVault',
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            // Temas
            theme: AppTheme.light(dynamicColorScheme: lightColorScheme),
            darkTheme: AppTheme.dark(dynamicColorScheme: darkColorScheme),
            themeMode: ThemeMode.system, // Luego se podría conectar con un Cubit si se desea reactivo
            // Localización
            locale: const Locale('es', 'ES'),
          );
        },
      ),
    );
  }
}
