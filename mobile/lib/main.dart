import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/auth/auth_controller.dart';
import 'core/preferences/app_preferences_controller.dart';
import 'core/routing/app_router.dart';
import 'core/theme/sprout_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'core/wallet_capture/wallet_capture_bridge.dart';
import 'shared/widgets/sprout_toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GoogleFonts.pendingFonts([
    GoogleFonts.fraunces(),
    GoogleFonts.inter(),
    GoogleFonts.ibmPlexMono(),
  ]);
  await AuthController.instance.initialize();
  await AppPreferencesController.instance.initialize();
  runApp(const ProviderScope(child: SproutApp()));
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
    // initialize() may stage a wallet sync announcement before this widget mounts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onAuthControllerChanged();
    });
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
      _tryShowWalletSyncAnnouncement(announcement, attempt: 0);
    });
  }

  void _tryShowWalletSyncAnnouncement(
    WalletCaptureSyncResult announcement, {
    required int attempt,
  }) {
    if (!mounted) return;
    if (AuthController.instance.pendingWalletSyncAnnouncement != announcement) {
      return;
    }

    final navigatorContext = AppRouter.rootNavigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) {
      if (attempt < 8) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tryShowWalletSyncAnnouncement(announcement, attempt: attempt + 1);
        });
      }
      return;
    }

    AuthController.instance.clearWalletSyncAnnouncement();

    final uploaded = announcement.created + announcement.duplicates;
    showSproutToast(
      navigatorContext,
      SproutToastData(
        title: 'Wallet sync complete',
        subtitle: '$uploaded offline transaction${uploaded == 1 ? '' : 's'} uploaded'
            '${announcement.skipped > 0 ? ' · ${announcement.skipped} need review' : ''}',
        kind: SproutToastKind.success,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Adopt native tokens and drain the wallet queue. Do not rotate refresh
      // tokens here — that raced with native reconnect sync and signed users out.
      unawaited(AuthController.instance.reconcileWalletCaptureSession());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeModeController.instance,
        AppPreferencesController.instance,
      ]),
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
