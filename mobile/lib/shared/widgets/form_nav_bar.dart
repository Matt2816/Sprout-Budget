import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Cancel / title / Save header — `.nav-form-bar` in
/// `screens-manage-forms.html`.
class SproutFormAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SproutFormAppBar({
    super.key,
    required this.title,
    this.onCancel,
    this.onSave,
    this.saveEnabled = true,
  });

  final String title;
  final VoidCallback? onCancel;
  final VoidCallback? onSave;
  final bool saveEnabled;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 18,
      title: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: onCancel ?? () => Navigator.of(context).maybePop(),
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Cancel',
                style: SproutFonts.body(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colors.inkSoft,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: SproutFonts.body(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ),
          Expanded(
            child: TextButton(
              onPressed: saveEnabled ? onSave : null,
              style: TextButton.styleFrom(
                alignment: Alignment.centerRight,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Save',
                style: SproutFonts.body(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: saveEnabled ? colors.navy : colors.inkSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
