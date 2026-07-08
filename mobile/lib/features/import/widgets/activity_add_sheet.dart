import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';

enum ActivityAddChoice { manual, import }

/// Bottom sheet chooser from wireframe 02b — manual add vs import statements.
Future<ActivityAddChoice?> showActivityAddSheet(BuildContext context) {
  final colors = context.sproutColors;
  return showModalBottomSheet<ActivityAddChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              border: Border.all(color: colors.hair),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.hair,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 14),
                _ActivityAddOption(
                  title: 'Add transaction manually',
                  subtitle: 'Enter one by hand',
                  icon: Icons.edit_outlined,
                  isPrimary: false,
                  onTap: () => Navigator.of(sheetContext).pop(ActivityAddChoice.manual),
                ),
                const SizedBox(height: 10),
                _ActivityAddOption(
                  title: 'Import statements',
                  subtitle: 'CSV · TSV · QIF · OFX · QFX · XML',
                  icon: Icons.upload_outlined,
                  isPrimary: true,
                  onTap: () => Navigator.of(sheetContext).pop(ActivityAddChoice.import),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ActivityAddOption extends StatelessWidget {
  const _ActivityAddOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isPrimary ? colors.navy : colors.hair,
                width: isPrimary ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isPrimary ? colors.navy : colors.slateTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 17,
                    color: isPrimary ? Colors.white : colors.slate,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: SproutFonts.body(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: SproutFonts.body(fontSize: 11, color: colors.inkSoft),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: isPrimary ? colors.navy : colors.slate),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
