import 'package:flutter/material.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/routing/shell_tab_refresh_mixin.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/wallet_capture/wallet_capture_bridge.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/settings_group.dart';
import '../../shared/widgets/source_chip.dart';
import '../../shared/widgets/sprout_button.dart';
import '../../shared/widgets/sprout_toast.dart';
import 'data/connect_fixtures.dart';
import 'models/connection_item.dart';

/// Connections hub — Email log · Plaid · Shortcuts · Notifications (DESIGN.md §10).
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen>
    with ShellTabRefreshMixin {
  ConnectionTab _tab = ConnectionTab.email;
  var _shortcutsRefreshToken = 0;

  @override
  int get shellTabIndex => 3;

  @override
  void onShellTabVisible() {
    if (_tab == ConnectionTab.shortcuts) {
      setState(() => _shortcutsRefreshToken++);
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
              'Connections',
              style: SproutFonts.body(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ),
          Text(
            'Multi-source capture — email, Plaid, wallet shortcuts, and notifications feed one deduplicated ledger.',
            style: SproutFonts.body(
              fontSize: 12,
              color: colors.inkSoft,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          _ConnectTabBar(
            selected: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
          const SizedBox(height: 16),
          switch (_tab) {
            ConnectionTab.email => _EmailLogPanel(
              inboxes: ConnectFixtures.emailInboxes,
              onAddInbox: () => _showInfoToast(
                context,
                'Email wizard',
                'IMAP setup, sender filters, and sync status — coming next.',
              ),
            ),
            ConnectionTab.plaid => _PlaidPanel(
              accounts: ConnectFixtures.plaidAccounts,
              onLinkBank: () => _showInfoToast(
                context,
                'Plaid Link',
                'Bank linking opens Plaid when the adapter is wired.',
              ),
            ),
            ConnectionTab.shortcuts => _ShortcutsPanel(
              key: ValueKey(_shortcutsRefreshToken),
            ),
            ConnectionTab.notifications => const _BridgePanel(
              title: 'Notifications',
              bridges: ConnectFixtures.notifications,
            ),
          },
        ],
      ),
    );
  }

  void _showInfoToast(BuildContext context, String title, String subtitle) {
    showSproutToast(
      context,
      SproutToastData(
        title: title,
        subtitle: subtitle,
        kind: SproutToastKind.info,
      ),
    );
  }
}

class _ConnectTabBar extends StatelessWidget {
  const _ConnectTabBar({
    required this.selected,
    required this.onSelected,
  });

  final ConnectionTab selected;
  final ValueChanged<ConnectionTab> onSelected;

  static const _tabs = [
    (ConnectionTab.email, 'Email'),
    (ConnectionTab.plaid, 'Plaid'),
    (ConnectionTab.shortcuts, 'Shortcuts'),
    (ConnectionTab.notifications, 'Notifs'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (tab, label) in _tabs) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: selected == tab ? colors.navy : colors.card,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => onSelected(tab),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected == tab ? colors.navy : colors.hair,
                      ),
                    ),
                    child: Text(
                      label,
                      style: SproutFonts.body(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected == tab ? Colors.white : colors.inkSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmailLogPanel extends StatelessWidget {
  const _EmailLogPanel({
    required this.inboxes,
    required this.onAddInbox,
  });

  final List<EmailInboxConnection> inboxes;
  final VoidCallback onAddInbox;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCard(
          label: 'Connected inboxes',
          children: [
            for (final inbox in inboxes)
              _InboxRow(inbox: inbox),
          ],
        ),
        Row(
          children: [
            SproutButton(
              label: 'Add inbox',
              variant: SproutButtonVariant.primary,
              onPressed: onAddInbox,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Email capture is less trusted than Plaid — low-confidence parses land in your review queue.',
          style: SproutFonts.body(
            fontSize: 11,
            color: colors.inkSoft,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _InboxRow extends StatelessWidget {
  const _InboxRow({required this.inbox});

  final EmailInboxConnection inbox;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: colors.goldTint,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.mail_outline_rounded,
                  size: 16,
                  color: colors.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inbox.address,
                      style: SproutFonts.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      inbox.lastSyncLabel,
                      style: SproutFonts.body(
                        fontSize: 11,
                        color: colors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SourceChip(label: 'EMAIL'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            inbox.auditLine,
            style: SproutFonts.mono(
              fontSize: 10,
              color: colors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaidPanel extends StatelessWidget {
  const _PlaidPanel({
    required this.accounts,
    required this.onLinkBank,
  });

  final List<PlaidConnection> accounts;
  final VoidCallback onLinkBank;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCard(
          label: 'Linked institutions',
          children: [
            for (final account in accounts) _PlaidRow(account: account),
          ],
        ),
        Row(
          children: [
            SproutButton(
              label: 'Link a bank',
              variant: SproutButtonVariant.primary,
              onPressed: onLinkBank,
            ),
          ],
        ),
      ],
    );
  }
}

class _PlaidRow extends StatelessWidget {
  const _PlaidRow({required this.account});

  final PlaidConnection account;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return SettingsRow(
      icon: Icons.account_balance_outlined,
      iconBackground: colors.incomeTint,
      iconForeground: colors.income,
      label: account.institutionName,
      value: account.lastSyncLabel,
      showChevron: true,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            account.accountSummary,
            style: SproutFonts.mono(
              fontSize: 10.5,
              color: colors.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          const SourceChip(label: 'PLAID'),
        ],
      ),
    );
  }
}

class _ShortcutsPanel extends StatefulWidget {
  const _ShortcutsPanel({super.key});

  @override
  State<_ShortcutsPanel> createState() => _ShortcutsPanelState();
}

class _ShortcutsPanelState extends State<_ShortcutsPanel> {
  var _pendingCount = 0;
  var _configured = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    try {
      final pending = await WalletCaptureBridge.getPendingCount();
      final configured = await WalletCaptureBridge.isConfigured();
      if (!mounted) return;
      setState(() {
        _pendingCount = pending;
        _configured = configured;
      });
    } catch (_) {
      // MethodChannel unavailable off iOS — keep defaults.
    }
  }

  Future<void> _openSetup() async {
    await WalletCaptureBridge.openShortcutsApp();
    if (!mounted) return;
    showSproutToast(
      context,
      const SproutToastData(
        title: 'Set up Wallet capture',
        subtitle:
            'Automation → Transaction → Run Immediately. Add Capture Wallet Transaction, then map Amount and Merchant to Shortcut Input. Turn off Show When Run.',
        kind: SproutToastKind.info,
      ),
    );
  }

  Future<void> _syncNow() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await WalletCaptureBridge.syncNow();
      await _refreshStatus();
      if (!mounted) return;
      final (title, subtitle, kind) = switch (result.status) {
        WalletCaptureSyncStatus.synced => (
            'Wallet sync complete',
            '${result.created + result.duplicates} uploaded'
                '${result.skipped > 0 ? ' · ${result.skipped} need review' : ''}',
            SproutToastKind.success,
          ),
        WalletCaptureSyncStatus.nothingToSync => (
            'Nothing to sync',
            'No pending wallet transactions.',
            SproutToastKind.info,
          ),
        WalletCaptureSyncStatus.offline => (
            'Offline',
            'Connect to the internet and try again.',
            SproutToastKind.error,
          ),
        WalletCaptureSyncStatus.notConfigured => (
            'Not configured',
            'Sign in to Sprout Budget first.',
            SproutToastKind.error,
          ),
        WalletCaptureSyncStatus.failed => (
            'Sync failed',
            result.message ?? 'Could not upload pending transactions.',
            SproutToastKind.error,
          ),
      };
      showSproutToast(
        context,
        SproutToastData(title: title, subtitle: subtitle, kind: kind),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final auth = AuthController.instance;
    final statusLabel = !_configured
        ? 'Sign in required'
        : _pendingCount > 0
            ? '$_pendingCount pending'
            : 'Ready';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsCard(
          label: 'Apple Wallet',
          children: [
            SettingsRow(
              icon: Icons.wallet_outlined,
              iconBackground: colors.goldTint,
              iconForeground: colors.gold,
              label: 'Capture Wallet Transaction',
              value: statusLabel,
              showChevron: true,
              onTap: auth.isAuthenticated ? _openSetup : null,
              trailing: Text(
                auth.isAuthenticated ? 'Set up' : 'Sign in',
                style: SproutFonts.body(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: colors.navy,
                ),
              ),
            ),
            if (_pendingCount > 0)
              SettingsRow(
                icon: Icons.cloud_upload_outlined,
                iconBackground: colors.slateTint,
                iconForeground: colors.navy,
                label: 'Pending offline captures',
                value: '$_pendingCount',
                showChevron: false,
              ),
          ],
        ),
        const SizedBox(height: 12),
        SproutButton(
          label: _busy ? 'Syncing…' : 'Sync now',
          variant: SproutButtonVariant.primary,
          onPressed: _busy || !auth.isAuthenticated ? null : _syncNow,
        ),
        const SizedBox(height: 12),
        Text(
          'One-time setup: tap each field (Amount, Merchant, Name, Card), choose Shortcut Input, then pick the matching Wallet field. Mapped fields show as blue variables, not gray placeholders. Turn off Show When Run so payments run silently. Test with a small Apple Pay purchase or by tapping a configured Wallet card.',
          style: SproutFonts.body(
            fontSize: 12,
            color: colors.inkSoft,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _BridgePanel extends StatelessWidget {
  const _BridgePanel({
    required this.title,
    required this.bridges,
  });

  final String title;
  final List<PlatformBridgeConnection> bridges;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      label: title,
      children: [
        for (final bridge in bridges) _BridgeRow(bridge: bridge),
      ],
    );
  }
}

class _BridgeRow extends StatelessWidget {
  const _BridgeRow({required this.bridge});

  final PlatformBridgeConnection bridge;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    final (iconBg, iconFg, statusLabel) = switch (bridge.status) {
      ConnectionStatus.connected => (
          colors.incomeTint,
          colors.income,
          'Connected',
        ),
      ConnectionStatus.setup => (colors.goldTint, colors.gold, 'Set up'),
      ConnectionStatus.unavailable => (
          colors.paper,
          colors.inkSoft,
          'Unavailable',
        ),
    };

    return SettingsRow(
      icon: bridge.id.contains('wallet')
          ? Icons.wallet_outlined
          : Icons.notifications_active_outlined,
      iconBackground: iconBg,
      iconForeground: iconFg,
      iconBorder: bridge.status == ConnectionStatus.unavailable
          ? colors.hair
          : null,
      label: bridge.title,
      value: statusLabel,
      showChevron: bridge.status != ConnectionStatus.unavailable,
      trailing: bridge.status == ConnectionStatus.unavailable
          ? null
          : Text(
              bridge.actionLabel,
              style: SproutFonts.body(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: colors.navy,
              ),
            ),
    );
  }
}
