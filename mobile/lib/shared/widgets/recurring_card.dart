import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import 'freq_badge.dart';
import 'sprout_toggle.dart';

/// Display data for one row inside a [RecurringCard].
///
/// This is a presentation-only contract (icon glyph + colors + strings) so
/// the shared widget never has to know about a feature-level domain model —
/// `features/recurring` maps its `RecurringItem` entities into this shape.
@immutable
class RecurringListItemData {
  const RecurringListItemData({
    required this.id,
    required this.name,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.frequencyLabel,
    required this.metaText,
    required this.amount,
    required this.nextLabel,
    required this.isActive,
  });

  final String id;
  final String name;
  final IconData icon;

  /// Category-tinted icon chip colors, used only while [isActive] is true —
  /// a paused item always renders with the muted/paper icon treatment,
  /// matching the "Paused" section of `screens-dashboard-activity.html`.
  final Color iconBackground;
  final Color iconForeground;

  /// e.g. `MONTHLY`, `WEEKLY`.
  final String frequencyLabel;

  /// e.g. `Direct deposit`, `Housing`, `Subscriptions`.
  final String metaText;

  /// Signed amount — positive for income, negative for expense.
  final double amount;

  /// e.g. `Next: Jul 1`, or `Paused` when [isActive] is false.
  final String nextLabel;

  final bool isActive;
}

/// Recurring row with details on the left and amount/actions on the right.
///
/// The explicit edit and delete controls keep every action discoverable while
/// the toggle remains available for quick pause/resume.
class RecurringListTile extends StatelessWidget {
  const RecurringListTile({
    super.key,
    required this.data,
    this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  final RecurringListItemData data;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  static const double _iconSize = 36;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final muted = !data.isActive;
    final amountColor = muted
        ? colors.inkSoft
        : (data.amount >= 0 ? colors.income : colors.expense);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 96),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: _iconSize,
              height: _iconSize,
              decoration: BoxDecoration(
                color: muted ? colors.paper : data.iconBackground,
                borderRadius: BorderRadius.circular(10),
                border: muted ? Border.all(color: colors.hair) : null,
              ),
              alignment: Alignment.center,
              child: Icon(
                data.icon,
                size: 17,
                color: muted ? colors.inkSoft : data.iconForeground,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      data.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SproutFonts.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FreqBadge(label: data.frequencyLabel),
                        Text(
                          data.metaText,
                          style: SproutFonts.body(
                            fontSize: 10.5,
                            color: colors.inkSoft,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data.isActive ? data.nextLabel : 'Paused',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SproutFonts.body(
                        fontSize: 10,
                        color: colors.inkSoft,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatSignedAmount(data.amount),
                  style: SproutFonts.mono(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: amountColor,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SproutToggle(value: data.isActive, onChanged: onToggle),
                    const SizedBox(width: 7),
                    _RecurringActionButton(
                      icon: Icons.edit_outlined,
                      color: colors.inkSoft,
                      onTap: onEdit,
                      tooltip: 'Edit recurring item',
                    ),
                    const SizedBox(width: 7),
                    _RecurringActionButton(
                      icon: Icons.delete_outline_rounded,
                      color: colors.expense,
                      onTap: onDelete,
                      tooltip: 'Delete recurring item',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringActionButton extends StatelessWidget {
  const _RecurringActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.hair),
          borderRadius: BorderRadius.circular(9),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 17, color: color),
          ),
        ),
      ),
    );
  }
}

/// Container card with a section label and a list of [RecurringListTile]s —
/// matches `.recurring-card` + `.settings-section-label` in
/// `screens-dashboard-activity.html` (e.g. the "Active" / "Paused" groups on
/// the Recurring screen).
class RecurringCard extends StatelessWidget {
  const RecurringCard({
    super.key,
    required this.label,
    required this.items,
    this.onToggleItem,
    this.onDeleteItem,
    this.onTapItem,
  });

  final String label;
  final List<RecurringListItemData> items;
  final void Function(String id, bool value)? onToggleItem;
  final void Function(String id)? onDeleteItem;
  final void Function(String id)? onTapItem;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 7),
            child: Text(
              label.toUpperCase(),
              style: SproutFonts.mono(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colors.inkSoft,
                letterSpacing: 0.6,
              ),
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.hair),
            RecurringListTile(
              data: items[i],
              onToggle: onToggleItem == null
                  ? null
                  : (value) => onToggleItem!(items[i].id, value),
              onDelete: onDeleteItem == null
                  ? null
                  : () => onDeleteItem!(items[i].id),
              onEdit: onTapItem == null ? null : () => onTapItem!(items[i].id),
            ),
          ],
        ],
      ),
    );
  }
}
