import BackgroundTasks
import Foundation
import Network

final class WalletCaptureSyncService {
    static let shared = WalletCaptureSyncService()

    private let queueStore: WalletCaptureQueueStore
    private let apiClient: WalletCaptureApiClient
    private let pathMonitor: NWPathMonitor
    private let monitorQueue = DispatchQueue(label: "com.sprout.budget.walletCapturePathMonitor")
    private var isMonitoring = false
    private var isSyncing = false
    private var isFlutterSessionReady = false
    private var lastPathSatisfied = false

    init(
        queueStore: WalletCaptureQueueStore = .shared,
        apiClient: WalletCaptureApiClient = .shared
    ) {
        self.queueStore = queueStore
        self.apiClient = apiClient
        self.pathMonitor = NWPathMonitor()
    }

    func start() {
        guard !isMonitoring else { return }
        isMonitoring = true

        pathMonitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            let satisfied = path.status == .satisfied
            if satisfied && !self.lastPathSatisfied && self.isFlutterSessionReady {
                Task {
                    let result = await self.syncPending()
                    self.notifyFlutterIfSynced(result)
                }
            }
            self.lastPathSatisfied = satisfied
        }
        pathMonitor.start(queue: monitorQueue)

        registerBackgroundTask()
        scheduleBackgroundRefresh()
    }

    /// Defer reconnect-triggered queue drain until Flutter has reconciled session tokens.
    func markFlutterSessionReady() {
        isFlutterSessionReady = true
    }

    private func notifyFlutterIfSynced(_ result: WalletCaptureSyncResult) {
        guard isFlutterSessionReady else { return }
        guard case .synced(let created, let duplicates, let skipped) = result else { return }
        guard created + duplicates > 0 else { return }
        WalletCaptureBridgePlugin.notifySyncCompleted(
            created: created,
            duplicates: duplicates,
            skipped: skipped
        )
    }

    func isNetworkAvailable() -> Bool {
        lastPathSatisfied
    }

    @discardableResult
    func syncPending() async -> WalletCaptureSyncResult {
        guard WalletCaptureConfig.isConfigured else {
            return .notConfigured
        }

        guard pathMonitor.currentPath.status == .satisfied else {
            return .offline
        }

        let pending = queueStore.listPending()
        guard !pending.isEmpty else {
            return .nothingToSync
        }

        guard !isSyncing else {
            return .nothingToSync
        }
        isSyncing = true
        defer { isSyncing = false }

        do {
            let payloads = pending.map(\.payload)
            let response = try await apiClient.postBatch(payloads: payloads)

            let removable = WalletCaptureBatchDrain.removableIds(
                pending: pending,
                batchResponse: response
            )
            queueStore.remove(ids: removable)

            let failures = WalletCaptureBatchDrain.failedIds(
                pending: pending,
                batchResponse: response
            )
            for failure in failures {
                queueStore.recordFailure(ids: [failure.id], error: failure.message)
            }

            scheduleBackgroundRefresh()
            return .synced(
                created: response.created,
                duplicates: response.duplicates,
                skipped: response.skipped
            )
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            queueStore.recordFailure(ids: pending.map(\.id), error: message)
            return .failed(message: message)
        }
    }

    func captureOnlineOrEnqueue(
        payload: WalletCapturePayload,
        idempotencyKey: String = UUID().uuidString
    ) async -> (savedOnline: Bool, message: String) {
        guard payload.hasMerchantOrName else {
            return (false, "Merchant or card name is required.")
        }

        if WalletCaptureConfig.isConfigured,
           WalletCaptureConfig.hasAuthCredentials,
           pathMonitor.currentPath.status == .satisfied {
            do {
                let result = try await apiClient.postSingle(
                    payload: payload,
                    idempotencyKey: idempotencyKey
                )
                switch result.statusCode {
                case 201:
                    return (true, "Transaction saved.")
                case 409:
                    return (true, "Transaction already exists.")
                case 422:
                    let message = result.response?.message ?? "Could not save transaction."
                    return (false, message)
                case 401:
                    return enqueueOffline(
                        payload: payload,
                        idempotencyKey: idempotencyKey,
                        message: "Saved offline — open Sprout Budget to refresh sign-in, then sync."
                    )
                default:
                    break
                }
            } catch let error as WalletCaptureApiError {
                switch error {
                case .unauthorized:
                    return enqueueOffline(
                        payload: payload,
                        idempotencyKey: idempotencyKey,
                        message: "Saved offline — open Sprout Budget and sign in to sync."
                    )
                case .httpError(let statusCode) where statusCode < 500:
                    return (false, error.localizedDescription)
                default:
                    break
                }
            } catch {
                // Network or server errors fall through to offline queue.
            }
        }

        if WalletCaptureConfig.isConfigured, !WalletCaptureConfig.hasAuthCredentials {
            return enqueueOffline(
                payload: payload,
                idempotencyKey: idempotencyKey,
                message: "Saved offline — open Sprout Budget and sign in to sync."
            )
        }

        return enqueueOffline(
            payload: payload,
            idempotencyKey: idempotencyKey,
            message: WalletCaptureConfig.isConfigured
                ? "Saved offline — will sync automatically."
                : "Saved offline — sign in to Sprout Budget to sync."
        )
    }

    private func enqueueOffline(
        payload: WalletCapturePayload,
        idempotencyKey: String,
        message: String
    ) -> (savedOnline: Bool, message: String) {
        do {
            _ = try queueStore.enqueue(idempotencyKey: idempotencyKey, payload: payload)
            return (false, message)
        } catch {
            return (false, "Could not save transaction offline.")
        }
    }

    // MARK: - Background refresh

    private func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: WalletCaptureConfig.bgTaskIdentifier,
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self.handleBackgroundRefresh(task: refreshTask)
        }
    }

    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: WalletCaptureConfig.bgTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) {
        scheduleBackgroundRefresh()

        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }

        Task {
            let result = await syncPending()
            switch result {
            case .failed, .offline, .notConfigured:
                task.setTaskCompleted(success: false)
            default:
                task.setTaskCompleted(success: true)
            }
        }
    }
}
