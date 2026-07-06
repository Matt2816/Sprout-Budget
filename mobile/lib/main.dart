import 'package:flutter/material.dart';

import 'core/routing/app_router.dart';
import 'core/theme/sprout_theme.dart';
import 'core/theme/theme_mode_controller.dart';

void main() {
  runApp(const SproutApp());
}

/// Bootstrap shell — feature modules land in Phase 1 sprints.
class SproutApp extends StatelessWidget {
  const SproutApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeModeController.instance,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Sprout',
          debugShowCheckedModeBanner: false,
          theme: SproutTheme.light(),
          darkTheme: SproutTheme.dark(),
          themeMode: ThemeModeController.instance.themeMode,
          routerConfig: AppRouter.router,
        );
      },
    );
  }
}
