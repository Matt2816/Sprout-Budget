import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/api/recurring_repository.dart';
import '../../core/routing/shell_tab_refresh_mixin.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/theme/theme_mode_controller.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/settings_group.dart';
import '../../shared/widgets/sprout_toggle.dart';
import 'widgets/currency_settings_row.dart';
/// Settings — port of "01 Settings — mode-aware" in
/// `screens-settings-feedback.html`.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with ShellTabRefreshMixin {
  final _recurring = RecurringRepository();

  var _notifications = true;
  var _budgetAlerts = true;
  String _recurringSubtitle = 'Loading…';

  @override
  int get shellTabIndex => 4;

  @override
  void onShellTabVisible() => _loadRecurringSummary();

  @override
  void initState() {
    super.initState();
    _loadRecurringSummary();
  }

  Future<void> _loadRecurringSummary() async {
    try {
      final summary = await _recurring.list();
      if (!mounted) return;
      final active = summary.items.where((item) => item.isActive).length;
      setState(() {
        _recurringSubtitle =
            '${formatCurrencyCompact(summary.monthlyRecurringOut)}/mo out · $active active';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _recurringSubtitle = 'Manage schedules');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Settings',
              style: SproutFonts.body(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ),
          ListenableBuilder(
            listenable: AuthController.instance,
            builder: (context, _) {
              final auth = AuthController.instance;
              return ModeBanner(
                title: auth.isSelfHost ? 'Self-hosted' : 'Sprout Cloud',
                subtitle: auth.isSelfHost
                    ? 'your PostgreSQL, your rules.'
                    : 'managed hosting, always-on connectivity.',
                selfHost: auth.isSelfHost,
              );
            },
          ),
          SettingsCard(
            label: 'Account',
            children: [
              ListenableBuilder(
                listenable: AuthController.instance,
                builder: (context, _) {
                  final auth = AuthController.instance;
                  return SettingsRow(
                    icon: Icons.person_outline_rounded,
                    iconBackground: colors.navy,
                    iconForeground: Colors.white,
                    label: 'Profile',
                    value: auth.displayName ?? 'Alex Chen',
                    showChevron: true,
                  );
                },
              ),
              SettingsRow(
                icon: Icons.credit_card_outlined,
                iconBackground: colors.incomeTint,
                iconForeground: colors.income,
                label: 'Linked accounts',
                value: '3 connected',
                showChevron: true,
              ),
              SettingsRow(
                icon: Icons.star_outline_rounded,
                iconBackground: colors.goldTint,
                iconForeground: colors.gold,
                label: 'Relay subscription',
                value: 'Not applicable',
              ),
            ],
          ),
          SettingsCard(
            label: 'Preferences',
            children: [
              SettingsToggleRow(
                icon: Icons.notifications_outlined,
                iconBackground: colors.slateTint,
                iconForeground: colors.slate,
                label: 'Notifications',
                value: _notifications,
                onChanged: (v) => setState(() => _notifications = v),
              ),
              SettingsToggleRow(
                icon: Icons.warning_amber_outlined,
                iconBackground: colors.expenseTint,
                iconForeground: colors.expense,
                label: 'Budget alerts',
                value: _budgetAlerts,
                onChanged: (v) => setState(() => _budgetAlerts = v),
              ),
              const CurrencySettingsRow(),
              ListenableBuilder(
                listenable: ThemeModeController.instance,
                builder: (context, _) {
                  final theme = ThemeModeController.instance;
                  return SettingsRow(
                    icon: theme.isDarkMode
                        ? Icons.dark_mode_outlined
                        : Icons.wb_sunny_outlined,
                    iconBackground: colors.paper,
                    iconForeground: colors.inkSoft,
                    iconBorder: colors.hair,
                    label: 'Appearance',
                    value: theme.appearanceLabel,
                    showChevron: false,
                    trailing: SproutToggle(
                      value: theme.isDarkMode,
                      onChanged: theme.setDarkMode,
                    ),
                  );
                },
              ),            ],
          ),
          SettingsCard(
            label: 'Security — never paywalled',
            children: [
              SettingsRow(
                icon: Icons.lock_outline_rounded,
                iconBackground: colors.paper,
                iconForeground: colors.inkSoft,
                iconBorder: colors.hair,
                label: 'Face ID & passcode',
                value: 'Coming soon',
              ),
              SettingsRow(
                icon: Icons.devices_outlined,
                iconBackground: colors.navy,
                iconForeground: Colors.white,
                label: 'Active sessions',
                value: '2 devices',
                showChevron: true,
              ),
              SettingsRow(
                icon: Icons.verified_user_outlined,
                iconBackground: colors.incomeTint,
                iconForeground: colors.income,
                label: 'Two-factor authentication',
                value: 'Coming soon',
              ),
            ],
          ),
          SettingsCard(
            label: 'Manage',
            children: [
              SettingsRow(
                icon: Icons.category_outlined,
                iconBackground: colors.navy,
                iconForeground: Colors.white,
                label: 'Categories',
                value: '4 budgets',
                showChevron: true,
                onTap: () => context.push('/settings/categories'),
              ),
              SettingsRow(
                icon: Icons.rule_rounded,
                iconBackground: colors.goldTint,
                iconForeground: colors.gold,
                label: 'Merchant rules',
                value: 'Auto-categorize',
                showChevron: true,
                onTap: () => context.push('/settings/merchant-rules'),
              ),
              SettingsRow(
                icon: Icons.event_repeat_rounded,
                iconBackground: colors.goldTint,
                iconForeground: colors.gold,
                label: 'Recurring income & expenses',
                value: _recurringSubtitle,
                showChevron: true,
                onTap: () => context.push('/settings/recurring'),
              ),
            ],
          ),
          SettingsCard(
            label: 'Data',
            children: [
              SettingsRow(
                icon: Icons.download_outlined,
                iconBackground: colors.slateTint,
                iconForeground: colors.slate,
                label: 'Export CSV',
                showChevron: true,
              ),
            ],
          ),
          ListenableBuilder(
            listenable: AuthController.instance,
            builder: (context, _) {
              final auth = AuthController.instance;
              final mode = auth.isSelfHost ? 'Self-hosted' : 'Sprout Cloud';
              final email = auth.email ?? 'alex@example.com';
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Signed in via $mode · $email',
                      textAlign: TextAlign.center,
                      style: SproutFonts.body(
                        fontSize: 10.5,
                        color: colors.inkSoft,
                        height: 1.4,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      AuthController.instance.signOut();
                      context.go('/welcome');
                    },
                    child: Text(
                      'Sign out',
                      style: SproutFonts.body(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.expense,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
