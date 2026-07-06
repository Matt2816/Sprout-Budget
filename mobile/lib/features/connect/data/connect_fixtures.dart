import '../models/connection_item.dart';

/// Mock connections data — replace with API once ingest adapters are wired.
abstract final class ConnectFixtures {
  static const List<EmailInboxConnection> emailInboxes = [
    EmailInboxConnection(
      id: 'inbox-chase',
      address: 'alerts@chase.com → alex@example.com',
      lastSyncLabel: 'Synced 12 min ago',
      auditLine: '142 messages parsed · 3 in review queue',
      isActive: true,
    ),
    EmailInboxConnection(
      id: 'inbox-amex',
      address: 'notify@americanexpress.com → alex@example.com',
      lastSyncLabel: 'Synced 1 hr ago',
      auditLine: '89 messages parsed · 1 in review queue',
      isActive: true,
    ),
  ];

  static const List<PlaidConnection> plaidAccounts = [
    PlaidConnection(
      id: 'plaid-chase',
      institutionName: 'Chase',
      accountSummary: 'Checking ·•••4821',
      lastSyncLabel: 'Synced 5 min ago',
      status: ConnectionStatus.connected,
    ),
    PlaidConnection(
      id: 'plaid-amex',
      institutionName: 'American Express',
      accountSummary: 'Gold Card ·•••1004',
      lastSyncLabel: 'Synced 22 min ago',
      status: ConnectionStatus.connected,
    ),
  ];

  static const List<PlatformBridgeConnection> shortcuts = [
    PlatformBridgeConnection(
      id: 'wallet-shortcut',
      title: 'Apple Wallet shortcut',
      subtitle: 'Capture card taps from iOS Shortcuts',
      status: ConnectionStatus.setup,
      actionLabel: 'Set up',
    ),
  ];

  static const List<PlatformBridgeConnection> notifications = [
    PlatformBridgeConnection(
      id: 'android-listener',
      title: 'Android notification listener',
      subtitle: 'Parse bank alerts from notification shade',
      status: ConnectionStatus.unavailable,
      actionLabel: 'Requires Android',
    ),
  ];
}
