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
        try await ensureAuthHeader()
        return try await postSingle(payload: payload, idempotencyKey: idempotencyKey, allowRefreshRetry: true)
    }

    func postBatch(payloads: [WalletCapturePayload]) async throws -> WalletCaptureBatchResponse {
        try await ensureAuthHeader()
        return try await postBatch(payloads: payloads, allowRefreshRetry: true)
    }

    private func postSingle(
        payload: WalletCapturePayload,
        idempotencyKey: String,
        allowRefreshRetry: Bool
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

        if http.statusCode == 401, allowRefreshRetry, await WalletCaptureTokenRefresher.refreshAccessToken() {
            return try await postSingle(
                payload: payload,
                idempotencyKey: idempotencyKey,
                allowRefreshRetry: false
            )
        }

        let decoded = try? JSONDecoder().decode(WalletCaptureIngestResponse.self, from: data)
        return (http.statusCode, decoded)
    }

    private func postBatch(
        payloads: [WalletCapturePayload],
        allowRefreshRetry: Bool
    ) async throws -> WalletCaptureBatchResponse {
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

        if http.statusCode == 401, allowRefreshRetry, await WalletCaptureTokenRefresher.refreshAccessToken() {
            return try await postBatch(payloads: payloads, allowRefreshRetry: false)
        }

        guard (200 ... 299).contains(http.statusCode) else {
            throw WalletCaptureApiError.httpError(statusCode: http.statusCode)
        }

        return try JSONDecoder().decode(WalletCaptureBatchResponse.self, from: data)
    }

    private func ensureAuthHeader() async throws {
        let access = WalletCaptureConfig.authToken?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !access.isEmpty {
            return
        }
        guard await WalletCaptureTokenRefresher.refreshAccessToken() else {
            throw WalletCaptureApiError.unauthorized
        }
    }

    private func applyAuth(_ request: inout URLRequest) {
        if let token = WalletCaptureConfig.authToken,
           !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
    }
}

enum WalletCaptureTokenRefresher {
    static func refreshAccessToken() async -> Bool {
        guard let refreshToken = currentRefreshToken(),
              let baseUrl = WalletCaptureConfig.apiBaseUrl else {
            return false
        }

        guard let url = URL(string: "\(WalletCaptureConfig.normalizedBaseUrl(baseUrl))/api/v1/auth/refresh") else {
            return false
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["refreshToken": refreshToken])
        request.timeoutInterval = 15

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                // Flutter may have rotated first — keep that session and retry ingest.
                return keychainHasNewerRefresh(than: refreshToken)
            }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let accessToken = json["accessToken"] as? String,
                  let rotatedRefresh = json["refreshToken"] as? String else {
                return keychainHasNewerRefresh(than: refreshToken)
            }
            WalletCaptureConfig.updateTokens(accessToken: accessToken, refreshToken: rotatedRefresh)
            WalletCaptureBridgePlugin.notifyTokensRefreshed(
                accessToken: accessToken,
                refreshToken: rotatedRefresh
            )
            return true
        } catch {
            return keychainHasNewerRefresh(than: refreshToken)
        }
    }

    private static func currentRefreshToken() -> String? {
        let token = WalletCaptureConfig.refreshToken?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return token.isEmpty ? nil : token
    }

    private static func keychainHasNewerRefresh(than sentRefresh: String) -> Bool {
        guard let latest = currentRefreshToken(), latest != sentRefresh else {
            return false
        }
        let access = WalletCaptureConfig.authToken?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return !access.isEmpty
    }
}

enum WalletCaptureApiError: Error, LocalizedError {
    case notConfigured
    case unauthorized
    case invalidResponse
    case httpError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Wallet capture is not configured. Sign in to Sprout Budget first."
        case .unauthorized:
            return "Wallet capture is not authorized. Open Sprout Budget and sign in."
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
