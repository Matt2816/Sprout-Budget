import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import 'sprout_button.dart';

/// Shows the delete confirmation modal — `.modal-card` in
/// `screens-settings-feedback.html`.
Future<bool> showDeleteConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'Delete',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: context.sproutColors.ink.withValues(alpha: 0.5),
    builder: (context) => _DeleteConfirmDialog(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
    ),
  );
  return result ?? false;
}

class _DeleteConfirmDialog extends StatelessWidget {
  const _DeleteConfirmDialog({
    required this.title,
    required this.body,
    required this.confirmLabel,
  });

  final String title;
  final String body;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 270),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 50,
              offset: const Offset(0, 20),
              spreadRadius: -12,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors.expenseTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: colors.expense,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: SproutFonts.display(fontSize: 17, color: colors.ink),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: SproutFonts.body(
                fontSize: 12.5,
                height: 1.5,
                color: colors.inkSoft,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                SproutButton(
                  label: 'Cancel',
                  variant: SproutButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                const SizedBox(width: 9),
                SproutButton(
                  label: confirmLabel,
                  variant: SproutButtonVariant.danger,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
