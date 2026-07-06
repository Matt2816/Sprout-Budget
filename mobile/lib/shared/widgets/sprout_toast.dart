import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

enum SproutToastKind { success, error, info }

/// Data for a Sprout toast — `.toast` in `css_components.css`.
@immutable
class SproutToastData {
  const SproutToastData({
    required this.title,
    this.subtitle,
    this.kind = SproutToastKind.success,
    this.actionLabel,
    this.actionColor,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final SproutToastKind kind;
  final String? actionLabel;
  final Color? actionColor;
  final VoidCallback? onAction;
}

/// Inline toast widget — used in [FeedbackScreen] and overlay toasts.
class SproutToast extends StatelessWidget {
  const SproutToast({
    super.key,
    required this.data,
    this.elevated = true,
  });

  final SproutToastData data;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final iconBg = switch (data.kind) {
      SproutToastKind.success => colors.income,
      SproutToastKind.error => colors.expense,
      SproutToastKind.info => colors.navy,
    };
    final icon = switch (data.kind) {
      SproutToastKind.success => Icons.check_rounded,
      SproutToastKind.error => Icons.warning_amber_rounded,
      SproutToastKind.info => Icons.info_outline_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                  spreadRadius: -10,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(icon, size: 13, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: SproutFonts.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                if (data.subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    data.subtitle!,
                    style: SproutFonts.body(
                      fontSize: 10.5,
                      color: colors.inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (data.actionLabel != null)
            GestureDetector(
              onTap: data.onAction,
              child: Text(
                data.actionLabel!,
                style: SproutFonts.body(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: data.actionColor ?? colors.navy,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shows a transient toast overlay above the bottom nav.
void showSproutToast(BuildContext context, SproutToastData data) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder: (context) => _ToastOverlay(
      data: data,
      onDismiss: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );

  overlay.insert(entry);
  Future<void>.delayed(const Duration(seconds: 4), () {
    if (entry.mounted) entry.remove();
  });
}

class _ToastOverlay extends StatelessWidget {
  const _ToastOverlay({required this.data, required this.onDismiss});

  final SproutToastData data;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 72;

    return Positioned(
      left: 18,
      right: 18,
      bottom: bottom,
      child: Material(
        color: Colors.transparent,
        child: SproutToast(
          data: SproutToastData(
            title: data.title,
            subtitle: data.subtitle,
            kind: data.kind,
            actionLabel: data.actionLabel,
            actionColor: data.actionColor,
            onAction: () {
              data.onAction?.call();
              onDismiss();
            },
          ),
        ),
      ),
    );
  }
}
