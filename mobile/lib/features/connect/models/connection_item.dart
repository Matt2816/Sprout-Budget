/// A capture source shown on the Connections hub — DESIGN.md §10 screen 7.
enum ConnectionTab { email, plaid, shortcuts, notifications }

/// Status of an individual connection row.
enum ConnectionStatus { connected, setup, unavailable }

/// Email inbox connected for bank-alert parsing.
class EmailInboxConnection {
  const EmailInboxConnection({
    required this.id,
    required this.address,
    required this.lastSyncLabel,
    required this.auditLine,
    required this.isActive,
  });

  final String id;
  final String address;
  final String lastSyncLabel;
  final String auditLine;
  final bool isActive;
}

/// Plaid-linked financial institution.
class PlaidConnection {
  const PlaidConnection({
    required this.id,
    required this.institutionName,
    required this.accountSummary,
    required this.lastSyncLabel,
    required this.status,
  });

  final String id;
  final String institutionName;
  final String accountSummary;
  final String lastSyncLabel;
  final ConnectionStatus status;
}

/// Platform bridge row (Shortcuts / Notifications).
class PlatformBridgeConnection {
  const PlatformBridgeConnection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.actionLabel,
  });

  final String id;
  final String title;
  final String subtitle;
  final ConnectionStatus status;
  final String actionLabel;
}
