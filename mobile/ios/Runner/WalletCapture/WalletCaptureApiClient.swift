import Foundation

final class WalletCaptureApiClient {
    static let shared = WalletCaptureApiClient()

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func postSingle(
        payload: WalletCapturePayload,
        idempotencyKey: String
    ) async throws -> (statusCode: Int, response: WalletCaptureIngestResponse?) {
        guard let url = WalletCaptureConfig.walletCaptureURL() else {
            throw WalletCaptureApiError.notConfigured
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        applyAuth(&request)
        request.httpBody = try JSONSerialization.data(withJSONObject: payload.toApiDictionary())
        request.timeoutInterval = 15

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw WalletCaptureApiError.invalidResponse
        }

        let decoded = try? JSONDecoder().decode(WalletCaptureIngestResponse.self, from: data)
        return (http.statusCode, decoded)
    }

    func postBatch(payloads: [WalletCapturePayload]) async throws -> WalletCaptureBatchResponse {
        guard let url = WalletCaptureConfig.walletCaptureBatchURL() else {
            throw WalletCaptureApiError.notConfigured
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyAuth(&request)

        let body = payloads.map { $0.toApiDictionary() }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 30

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw WalletCaptureApiError.invalidResponse
        }
        guard (200 ... 299).contains(http.statusCode) else {
            throw WalletCaptureApiError.httpError(statusCode: http.statusCode)
        }

        return try JSONDecoder().decode(WalletCaptureBatchResponse.self, from: data)
    }

    private func applyAuth(_ request: inout URLRequest) {
        if let token = WalletCaptureConfig.authToken,
           !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }
}

enum WalletCaptureApiError: Error, LocalizedError {
    case notConfigured
    case invalidResponse
    case httpError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Wallet capture is not configured. Sign in to Sprout Budget first."
        case .invalidResponse:
            return "Invalid server response."
        case .httpError(let statusCode):
            return "Server returned HTTP \(statusCode)."
        }
    }
}

enum WalletCaptureBatchDrain {
    static func removableIds(
        pending: [PendingWalletCapture],
        batchResponse: WalletCaptureBatchResponse
    ) -> Set<String> {
        var ids = Set<String>()
        for item in batchResponse.items {
            guard item.index >= 0, item.index < pending.count else { continue }
            let status = item.status.lowercased()
            if status == "created" || status == "duplicate" {
                ids.insert(pending[item.index].id)
            }
        }
        return ids
    }

    static func failedIds(
        pending: [PendingWalletCapture],
        batchResponse: WalletCaptureBatchResponse
    ) -> [(id: String, message: String)] {
        var failures: [(String, String)] = []
        for item in batchResponse.items {
            guard item.index >= 0, item.index < pending.count else { continue }
            let status = item.status.lowercased()
            if status == "skipped" {
                let message = item.message ?? "Skipped by server"
                failures.append((pending[item.index].id, message))
            }
        }
        return failures
    }
}
