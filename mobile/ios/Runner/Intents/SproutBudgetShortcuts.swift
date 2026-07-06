import AppIntents

struct SproutBudgetShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CaptureWalletTransactionIntent(),
            phrases: [
                "Capture wallet transaction in \(.applicationName)",
                "Log wallet purchase in \(.applicationName)",
                "Save wallet transaction in \(.applicationName)",
            ],
            shortTitle: "Capture Wallet Transaction",
            systemImageName: "wallet.pass.fill"
        )
        AppShortcut(
            intent: SyncPendingWalletCapturesIntent(),
            phrases: [
                "Sync pending wallet transactions in \(.applicationName)",
                "Sync wallet transactions in \(.applicationName)",
            ],
            shortTitle: "Sync Pending Wallet",
            systemImageName: "arrow.triangle.2.circlepath"
        )
    }

    static var shortcutTileColor: ShortcutTileColor = .teal
}
