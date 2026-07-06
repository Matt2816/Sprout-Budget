import Foundation

final class WalletCaptureQueueStore {
    static let shared = WalletCaptureQueueStore()

    private let queue = DispatchQueue(label: "com.sprout.budget.walletCaptureQueue")
    private let storageDirectory: URL
    private let jsonlURL: URL

    init(storageDirectory: URL? = nil) {
        if let storageDirectory {
            self.storageDirectory = storageDirectory
        } else if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: WalletCaptureConfig.appGroupId
        ) {
            self.storageDirectory = groupURL
        } else {
            let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
                .appendingPathComponent("WalletCapture", isDirectory: true)
            self.storageDirectory = fallback
        }

        jsonlURL = self.storageDirectory.appendingPathComponent("pending_wallet_captures.jsonl")
        try? FileManager.default.createDirectory(at: self.storageDirectory, withIntermediateDirectories: true)
    }

    func pendingCount() -> Int {
        queue.sync { readAll().count }
    }

    func enqueue(
        idempotencyKey: String,
        payload: WalletCapturePayload,
        id: String = UUID().uuidString
    ) throws -> PendingWalletCapture {
        let capture = PendingWalletCapture(
            id: id,
            idempotencyKey: idempotencyKey,
            payload: payload,
            createdAt: Date(),
            attempts: 0,
            lastError: nil
        )

        try queue.sync {
            try append(capture)
        }
        return capture
    }

    func listPending() -> [PendingWalletCapture] {
        queue.sync { readAll() }
    }

    func remove(ids: Set<String>) {
        queue.sync {
            let remaining = readAll().filter { !ids.contains($0.id) }
            writeAll(remaining)
        }
    }

    func recordFailure(ids: [String], error: String) {
        queue.sync {
            var captures = readAll()
            for index in captures.indices where ids.contains(captures[index].id) {
                captures[index].attempts += 1
                captures[index].lastError = error
            }
            writeAll(captures)
        }
    }

    // MARK: - JSONL storage

    private func append(_ capture: PendingWalletCapture) throws {
        let data = try JSONEncoder().encode(capture)
        guard var line = String(data: data, encoding: .utf8) else {
            throw WalletCaptureQueueError.encodingFailed
        }
        line.append("\n")

        if FileManager.default.fileExists(atPath: jsonlURL.path) {
            let handle = try FileHandle(forWritingTo: jsonlURL)
            defer { try? handle.close() }
            try handle.seekToEnd()
            if let lineData = line.data(using: .utf8) {
                try handle.write(contentsOf: lineData)
            }
        } else {
            try line.write(to: jsonlURL, atomically: true, encoding: .utf8)
        }
    }

    private func readAll() -> [PendingWalletCapture] {
        guard let content = try? String(contentsOf: jsonlURL, encoding: .utf8) else {
            return []
        }
        let decoder = JSONDecoder()
        return content
            .split(separator: "\n", omittingEmptySubsequences: true)
            .compactMap { line in
                guard let data = String(line).data(using: .utf8) else { return nil }
                return try? decoder.decode(PendingWalletCapture.self, from: data)
            }
            .sorted { $0.createdAt < $1.createdAt }
    }

    private func writeAll(_ captures: [PendingWalletCapture]) {
        let encoder = JSONEncoder()
        let lines = captures.compactMap { capture -> String? in
            guard let data = try? encoder.encode(capture) else { return nil }
            return String(data: data, encoding: .utf8)
        }
        let content = lines.joined(separator: "\n")
        if content.isEmpty {
            try? FileManager.default.removeItem(at: jsonlURL)
        } else {
            try? (content + "\n").write(to: jsonlURL, atomically: true, encoding: .utf8)
        }
    }
}

enum WalletCaptureQueueError: Error {
    case storageUnavailable
    case encodingFailed
}
