import AppIntents
import Foundation

struct CaptureWalletTransactionIntent: AppIntent {
    static var title: LocalizedStringResource = "Capture Wallet Transaction"
    static var description = IntentDescription(
        "Send an Apple Wallet transaction to Sprout Budget. Category is optional — Sprout auto-categorizes from the merchant."
    )
    static var openAppWhenRun: Bool = false

    @Parameter(
        title: "Amount",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var amount: String?

    @Parameter(
        title: "Merchant",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var merchant: String?

    @Parameter(
        title: "Name",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var name: String?

    @Parameter(
        title: "Card",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var card: String?

    @Parameter(
        title: "Location",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var location: String?

    @Parameter(
        title: "Date",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var date: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Capture \(\.$amount) at \(\.$merchant)") {
            \.$name
            \.$card
            \.$location
            \.$date
        }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let payload = WalletCaptureIntentResolver.resolve(
            amount: amount,
            merchant: merchant,
            name: name,
            card: card,
            date: date,
            location: location
        ) else {
            return .result(
                dialog: IntentDialog(
                    stringLiteral: "Wallet fields are not mapped. In Shortcuts, tap Amount and Merchant, choose Shortcut Input, then pick Amount and Merchant. Turn off Show When Run."
                )
            )
        }

        let idempotencyKey = UUID().uuidString
        let result = await WalletCaptureSyncService.shared.captureOnlineOrEnqueue(
            payload: payload,
            idempotencyKey: idempotencyKey
        )

        if !result.savedOnline {
            WalletCaptureSyncService.shared.scheduleBackgroundRefresh()
        }

        return .result(dialog: IntentDialog(stringLiteral: result.message))
    }
}
