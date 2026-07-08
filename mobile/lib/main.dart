import 'dart:async';

import 'package:flutter/material.dart';

import 'core/auth/auth_controller.dart';
import 'core/routing/app_router.dart';
import 'core/theme/sprout_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'core/wallet_capture/wallet_capture_bridge.dart';
import 'shared/widgets/sprout_toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthController.instance.initialize();
  runApp(const SproutApp());
}

/// Bootstrap shell — feature modules land in Phase 1 sprints.
class SproutApp extends StatefulWidget {
  const SproutApp({super.key});

  @override
  State<SproutApp> createState() => _SproutAppState();
}

class _SproutAppState extends State<SproutApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AuthController.instance.addListener(_onAuthControllerChanged);
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_onAuthControllerChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onAuthControllerChanged() {
    final announcement = AuthController.instance.pendingWalletSyncAnnouncement;
    if (announcement == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AuthController.instance.pendingWalletSyncAnnouncement != announcement) {
        return;
      }
      AuthController.instance.clearWalletSyncAnnouncement();

      final context = AppRouter.rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;

      final uploaded = announcement.created + announcement.duplicates;
      showSproutToast(
        context,
        SproutToastData(
          title: 'Wallet sync complete',
          subtitle: '$uploaded offline transaction${uploaded == 1 ? '' : 's'} uploaded'
              '${announcement.skipped > 0 ? ' · ${announcement.skipped} need review' : ''}',
          kind: SproutToastKind.success,
        ),
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(AuthController.instance.reconcileWalletCaptureSession());
    }
  }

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
