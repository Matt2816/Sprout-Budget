import 'package:flutter/material.dart';

import '../../../core/preferences/app_preferences_controller.dart';
import '../../../core/preferences/supported_currencies.dart';
import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../shared/widgets/settings_group.dart';

/// Settings → Preferences currency picker.
class CurrencySettingsRow extends StatelessWidget {
  const CurrencySettingsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return ListenableBuilder(
      listenable: AppPreferencesController.instance,
      builder: (context, _) {
        final prefs = AppPreferencesController.instance;
        return SettingsRow(
          icon: Icons.payments_outlined,
          iconBackground: colors.incomeTint,
          iconForeground: colors.income,
          label: 'Currency',
          value: prefs.currency.label,
          showChevron: true,
          onTap: () => _showCurrencyPicker(context),
        );
      },
    );
  }

  Future<void> _showCurrencyPicker(BuildContext context) async {
    final colors = context.sproutColors;
    final prefs = AppPreferencesController.instance;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.hair,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Text(
                  'Choose currency',
                  style: SproutFonts.body(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: SupportedCurrencies.all.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, thickness: 1, color: colors.hair),
                  itemBuilder: (context, index) {
                    final option = SupportedCurrencies.all[index];
                    final selected = option.code == prefs.currencyCode;
                    return ListTile(
                      title: Text(
                        option.label,
                        style: SproutFonts.body(
                          fontSize: 13.5,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected ? colors.navy : colors.ink,
                        ),
                      ),
                      trailing: selected
                          ? Icon(Icons.check_rounded, color: colors.income, size: 20)
                          : null,
                      onTap: () async {
                        await prefs.setCurrencyCode(option.code);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
