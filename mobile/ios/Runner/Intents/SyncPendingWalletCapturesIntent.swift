import AppIntents
import Foundation

struct SyncPendingWalletCapturesIntent: AppIntent {
    static var title: LocalizedStringResource = "Sync Pending Wallet Transactions"
    static var description = IntentDescription(
        "Upload wallet transactions that were saved offline to Sprout Budget."
    )
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = await WalletCaptureSyncService.shared.syncPending()

        let message: String
        switch result {
        case .nothingToSync:
            message = "No pending wallet transactions."
        case .synced(let created, let duplicates, let skipped):
            let total = created + duplicates
            if skipped > 0 {
                message = "Synced \(total) transaction(s). \(skipped) need review in Sprout."
            } else {
                message = "Synced \(total) transaction(s)."
            }
        case .failed(let errorMessage):
            message = "Sync failed: \(errorMessage)"
        case .offline:
            message = "No network connection. Try again when online."
        case .notConfigured:
            message = "Sign in to Sprout Budget to configure wallet capture."
        }

        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}
