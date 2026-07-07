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

/// Resolves Wallet automation Shortcut Input into the ingest payload.
enum WalletCaptureIntentResolver {
    static func resolve(
        amount: String?,
        merchant: String?,
        name: String?,
        card: String?,
        date: String?,
        location: String?
    ) -> WalletCapturePayload? {
        guard let normalizedAmount = normalizeAmount(amount) else {
            return nil
        }

        let payload = WalletCapturePayload(
            name: firstNonEmpty(name, card),
            merchant: trim(merchant),
            amount: normalizedAmount,
            date: resolveDate(date),
            location: trim(location)
        )

        return payload.hasMerchantOrName ? payload : nil
    }

    static func normalizeAmount(_ raw: String?) -> String? {
        guard let trimmed = trim(raw) else { return nil }

        let cleaned = trimmed
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleaned.isEmpty,
              cleaned.range(of: #"^-?\d+(\.\d+)?$"#, options: .regularExpression) != nil else {
            return nil
        }

        return cleaned
    }

    static func resolveDate(_ raw: String?) -> String {
        if let trimmed = trim(raw) {
            return trimmed
        }
        return defaultWalletDateString()
    }

    static func defaultWalletDateString(now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "MMMM d, yyyy 'at' h:mm:ss a"
        let base = formatter.string(from: now)
        let timeZone = TimeZone.current.abbreviation() ?? "UTC"
        return "\(base) \(timeZone)"
    }

    private static func firstNonEmpty(_ values: String?...) -> String? {
        for value in values {
            if let trimmed = trim(value) {
                return trimmed
            }
        }
        return nil
    }

    private static func trim(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
