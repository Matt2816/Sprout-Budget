import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/sprout_toast.dart';

/// Toast feedback gallery — port of "03 Feedback — toasts" in
/// `screens-settings-feedback.html`.
class FeedbackScreen extends StatelessWidget {
  const FeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        title: const Text('Feedback'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            Text(
              'Toasts confirm what happened without blocking the screen. '
              'Destructive actions get Undo instead of a second confirm click.',
              style: SproutFonts.body(
                fontSize: 12.5,
                height: 1.5,
                color: colors.inkSoft,
              ),
            ),
            const SizedBox(height: 14),
            const SproutToast(
              data: SproutToastData(
                title: 'Transaction added',
                subtitle: 'Whole Foods · −\$64.18',
                kind: SproutToastKind.success,
              ),
            ),
            const SizedBox(height: 10),
            SproutToast(
              data: SproutToastData(
                title: 'Transaction deleted',
                kind: SproutToastKind.info,
                actionLabel: 'Undo',
                onAction: () {},
              ),
            ),
            const SizedBox(height: 10),
            const SproutToast(
              data: SproutToastData(
                title: 'Recurring saved',
                subtitle: 'Next charge Jul 1',
                kind: SproutToastKind.success,
              ),
            ),
            const SizedBox(height: 10),
            SproutToast(
              data: SproutToastData(
                title: "Couldn't save changes",
                subtitle: 'Check your connection and try again',
                kind: SproutToastKind.error,
                actionLabel: 'Retry',
                actionColor: colors.expense,
                onAction: () {},
              ),
            ),
            const SizedBox(height: 10),
            const SproutToast(
              data: SproutToastData(
                title: 'Category renamed',
                subtitle: '"Dining Out" → "Restaurants"',
                kind: SproutToastKind.info,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              decoration: BoxDecoration(
                color: colors.navyDeep,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LIVE ON SCREEN',
                    style: SproutFonts.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const SproutToast(
                    elevated: true,
                    data: SproutToastData(
                      title: 'Sync complete',
                      subtitle: '3 new transactions imported',
                      kind: SproutToastKind.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () {
                  showSproutToast(
                    context,
                    const SproutToastData(
                      title: 'Sync complete',
                      subtitle: '3 new transactions imported',
                      kind: SproutToastKind.success,
                    ),
                  );
                },
                child: Text(
                  'Show live toast overlay',
                  style: SproutFonts.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.navy,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
