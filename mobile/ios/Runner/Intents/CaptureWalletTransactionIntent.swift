import AppIntents
import Foundation

struct CaptureWalletTransactionIntent: AppIntent {
    static var title: LocalizedStringResource = "Capture Wallet Transaction"
    static var description = IntentDescription(
        "Send an Apple Wallet transaction to Sprout Budget. Category is optional — Sprout auto-categorizes from the merchant."
    )
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Card Name")
    var name: String?

    @Parameter(title: "Merchant")
    var merchant: String?

    @Parameter(title: "Amount")
    var amount: String

    @Parameter(title: "Date")
    var date: String

    @Parameter(title: "Location")
    var location: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Capture \(\.$amount) at \(\.$merchant)") {
            \.$name
            \.$location
        }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let payload = WalletCapturePayload(
            name: name,
            merchant: merchant,
            amount: amount,
            date: date,
            location: location
        )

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
