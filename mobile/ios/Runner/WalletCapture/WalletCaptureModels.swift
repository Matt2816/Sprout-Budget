import Foundation

struct WalletCapturePayload: Codable, Equatable {
    var name: String?
    var merchant: String?
    var amount: String
    var date: String
    var location: String?

    func toApiDictionary() -> [String: Any] {
        var dict: [String: Any] = [
            "Amount": amount,
            "Date": date,
        ]
        if let name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            dict["Name"] = name
        }
        if let merchant, !merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            dict["Merchant"] = merchant
        }
        if let location, !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            dict["Location"] = location
        }
        return dict
    }

    var hasMerchantOrName: Bool {
        let merchantPresent = merchant?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        let namePresent = name?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        return merchantPresent || namePresent
    }
}

struct PendingWalletCapture: Codable, Equatable {
    let id: String
    let idempotencyKey: String
    let payload: WalletCapturePayload
    let createdAt: Date
    var attempts: Int
    var lastError: String?
}

struct WalletCaptureBatchItemResponse: Codable, Equatable {
    let index: Int
    let status: String
    let message: String?
    let transactionId: String?
}

struct WalletCaptureBatchResponse: Codable, Equatable {
    let total: Int
    let created: Int
    let duplicates: Int
    let skipped: Int
    let items: [WalletCaptureBatchItemResponse]
}

enum WalletCaptureIngestStatus: String, Codable {
    case created
    case duplicate
    case skipped
    case review
}

struct WalletCaptureIngestResponse: Codable {
    let status: WalletCaptureIngestStatus
    let message: String?
}

enum WalletCaptureSyncResult: Equatable {
    case nothingToSync
    case synced(created: Int, duplicates: Int, skipped: Int)
    case failed(message: String)
    case offline
    case notConfigured
}
