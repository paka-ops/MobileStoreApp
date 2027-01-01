import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/di/app_dependencies.dart';
import 'package:mobile_store_app/core/router/app_router.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_theme.dart';
import 'package:mobile_store_app/core/widgets/common/app_background.dart';

import 'core/services/sound_service.dart';

// Clé globale du ScaffoldMessenger (snackbars au-dessus de tout)
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoundService.init();

  // Socle offline-first : base locale (paresseuse), transport HTTP et session
  // persistée. `create()` ne fait aucune I/O, il ne peut donc pas retarder le
  // premier écran ni échouer au lancement.
  final AppDependencies dependencies = AppDependencies.create();

  runApp(
    AppScope(
      dependencies: dependencies,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp();

  @override
  State createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkMode,
      builder: (context, isDark, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: "BouTiKa",
        theme: buildAppTheme(false),
        darkTheme: buildAppTheme(true),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        // Toile de fond unique : dégradé lavande derrière toutes les pages
        // (les écrans utilisent un Scaffold transparent).
        builder: (context, child) => AppBackground(
          child: child ?? const SizedBox.shrink(),
        ),
        scaffoldMessengerKey: rootScaffoldMessengerKey,
        // Table de routage centralisée dans `core/router/app_router.dart`.
        initialRoute: AppRouter.initialRoute,
        routes: AppRouter.routes,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
