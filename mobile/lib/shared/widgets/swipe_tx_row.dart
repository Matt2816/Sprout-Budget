import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import 'tx_row.dart';

/// Swipe-left row with Edit + Delete actions — `.swipe-row` in
/// `screens-settings-feedback.html`.
class SwipeTxRow extends StatefulWidget {
  const SwipeTxRow({
    super.key,
    required this.data,
    this.onEdit,
    this.onDelete,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final TxRowData data;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final EdgeInsets padding;

  static const double _actionWidth = 58;
  static const double _actionsTotal = _actionWidth * 2;

  @override
  State<SwipeTxRow> createState() => _SwipeTxRowState();
}

class _SwipeTxRowState extends State<SwipeTxRow> {
  double _offset = 0;

  void _snapOpen() => setState(() => _offset = -SwipeTxRow._actionsTotal);

  void _snapClosed() => setState(() => _offset = 0);

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return ClipRRect(
      child: SizedBox(
        height: 64,
        child: Stack(
          children: [
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _SwipeAction(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    background: colors.slate,
                    onTap: () {
                      _snapClosed();
                      widget.onEdit?.call();
                    },
                  ),
                  _SwipeAction(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    background: colors.expense,
                    onTap: () {
                      _snapClosed();
                      widget.onDelete?.call();
                    },
                  ),
                ],
              ),
            ),
            GestureDetector(
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _offset = (_offset + details.delta.dx)
                      .clamp(-SwipeTxRow._actionsTotal, 0);
                });
              },
              onHorizontalDragEnd: (details) {
                final open =
                    _offset < -SwipeTxRow._actionsTotal / 2 ||
                    details.primaryVelocity != null &&
                        details.primaryVelocity! < -200;
                open ? _snapOpen() : _snapClosed();
              },
              child: Transform.translate(
                offset: Offset(_offset, 0),
                child: ColoredBox(
                  color: colors.card,
                  child: SizedBox(
                    height: 64,
                    width: double.infinity,
                    child: Padding(
                      padding: widget.padding,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TxRow(data: widget.data, compact: true),
                      ],
                    ),
                    ),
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

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.label,
    required this.icon,
    required this.background,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: SwipeTxRow._actionWidth,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(height: 4),
              Text(
                label,
                style: SproutFonts.body(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card container for a list of swipe rows — `.swipe-demo`.
class SwipeTxGroup extends StatelessWidget {
  const SwipeTxGroup({super.key, required this.children});

  final List<Widget> children;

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
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.hair),
            children[i],
          ],
        ],
      ),
    );
  }
}
