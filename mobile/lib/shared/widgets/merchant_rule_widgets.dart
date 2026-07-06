import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import 'source_chip.dart';
import 'sprout_icon_button.dart';

/// Gold suggestion banner — `.suggestion-banner` in
/// `screens-manage-forms.html`.
class MerchantSuggestionBanner extends StatelessWidget {
  const MerchantSuggestionBanner({
    super.key,
    required this.transactionCount,
    required this.merchantName,
    required this.categoryName,
    this.onAccept,
    this.onDismiss,
  });

  final int transactionCount;
  final String merchantName;
  final String categoryName;
  final VoidCallback? onAccept;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.goldTint,
        border: Border.all(color: colors.gold),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: colors.gold,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.bolt_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: SproutFonts.body(
                      fontSize: 12,
                      color: colors.ink,
                      height: 1.45,
                    ),
                    children: [
                      const TextSpan(text: 'We noticed '),
                      TextSpan(
                        text: '$transactionCount transactions',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' from "$merchantName" — always categorize these as '),
                      TextSpan(
                        text: categoryName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: '?'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _SuggestionButton(
                      label: 'Dismiss',
                      primary: false,
                      onTap: onDismiss,
                    ),
                    const SizedBox(width: 8),
                    _SuggestionButton(
                      label: 'Create rule',
                      primary: true,
                      onTap: onAccept,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionButton extends StatelessWidget {
  const _SuggestionButton({
    required this.label,
    required this.primary,
    this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Material(
      color: primary ? colors.navy : colors.card,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: primary ? null : Border.all(color: colors.hair),
          ),
          child: Text(
            label,
            style: SproutFonts.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: primary ? Colors.white : colors.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}

/// Auto / manual badge — `.source-badge` in `screens-manage-forms.html`.
class RuleSourceBadge extends StatelessWidget {
  const RuleSourceBadge({super.key, required this.isAutomatic});

  final bool isAutomatic;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isAutomatic ? colors.slateTint : colors.navy,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isAutomatic ? 'AUTO' : 'MANUAL',
        style: SproutFonts.body(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.27,
          color: isAutomatic ? colors.slate : Colors.white,
        ),
      ),
    );
  }
}

/// Merchant rule list row — `.rule-row` in `screens-manage-forms.html`.
class MerchantRuleRow extends StatelessWidget {
  const MerchantRuleRow({
    super.key,
    required this.merchantName,
    required this.matchLabel,
    required this.categoryLabel,
    required this.categoryBackground,
    required this.categoryForeground,
    required this.isAutomatic,
    this.onEdit,
    this.onDelete,
  });

  final String merchantName;
  final String matchLabel;
  final String categoryLabel;
  final Color categoryBackground;
  final Color categoryForeground;
  final bool isAutomatic;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RuleSourceBadge(isAutomatic: isAutomatic),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchantName,
                    style: SproutFonts.body(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    matchLabel,
                    style: SproutFonts.mono(
                      fontSize: 10,
                      color: colors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            CatTag(
              label: categoryLabel,
              background: categoryBackground,
              foreground: categoryForeground,
            ),
            const SizedBox(width: 6),
            SproutIconButton(
              icon: Icons.edit_outlined,
              onTap: onEdit,
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 6),
              SproutIconButton(
                icon: Icons.delete_outline_rounded,
                iconColor: colors.expense,
                onTap: onDelete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
