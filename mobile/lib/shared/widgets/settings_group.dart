import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import 'sprout_toggle.dart';

/// Deployment mode banner — `.mode-banner` in `css_components.css`.
class ModeBanner extends StatelessWidget {
  const ModeBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.selfHost = false,
  });

  final String title;
  final String subtitle;
  final bool selfHost;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final background = selfHost ? colors.slateTint : colors.incomeTint;
    final border = selfHost ? colors.slate : colors.income;
    final iconBg = selfHost ? colors.slate : colors.income;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(
              selfHost ? Icons.dns_outlined : Icons.cloud_outlined,
              size: 15,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: SproutFonts.body(
                  fontSize: 11.5,
                  height: 1.4,
                  color: colors.ink,
                ),
                children: [
                  TextSpan(
                    text: title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' — $subtitle'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grouped settings card — `.settings-card` + `.settings-section-label`.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.label,
    required this.children,
  });

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
                letterSpacing: 0.6,
                color: colors.inkSoft,
              ),
            ),
          ),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.hair),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Single settings row — `.settings-row` in `css_components.css`.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.label,
    this.value,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.iconBorder,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String label;
  final String? value;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final Color? iconBorder;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(9),
                    border: iconBorder != null
                        ? Border.all(color: iconBorder!)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 16, color: iconForeground),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: SproutFonts.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                    ),
                  ),
                ),
                if (value != null) ...[
                  Text(
                    value!,
                    style: SproutFonts.body(
                      fontSize: 11.5,
                      color: colors.inkSoft,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                trailing ??
                    (showChevron
                        ? Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: colors.inkSoft,
                          )
                        : const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Settings row with a trailing [SproutToggle].
class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.label,
    required this.value,
    required this.onChanged,
    this.iconBorder,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? iconBorder;

  @override
  Widget build(BuildContext context) {
    return SettingsRow(
      icon: icon,
      iconBackground: iconBackground,
      iconForeground: iconForeground,
      iconBorder: iconBorder,
      label: label,
      trailing: SproutToggle(value: value, onChanged: onChanged),
    );
  }
}
