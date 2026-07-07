import XCTest

@testable import Runner

final class WalletCaptureTests: XCTestCase {
    func testBatchDrainRemovesCreatedAndDuplicateItems() {
        let pending = [
            PendingWalletCapture(
                id: "a",
                idempotencyKey: "k1",
                payload: WalletCapturePayload(
                    name: "Visa",
                    merchant: "Starbucks",
                    amount: "5.75",
                    date: "January 15, 2026 at 3:45:12 PM EST",
                    location: nil
                ),
                createdAt: Date(),
                attempts: 0,
                lastError: nil
            ),
            PendingWalletCapture(
                id: "b",
                idempotencyKey: "k2",
                payload: WalletCapturePayload(
                    name: "Visa",
                    merchant: "Target",
                    amount: "42.10",
                    date: "January 16, 2026 at 10:00:00 AM EST",
                    location: nil
                ),
                createdAt: Date(),
                attempts: 0,
                lastError: nil
            ),
        ]

        let response = WalletCaptureBatchResponse(
            total: 2,
            created: 1,
            duplicates: 1,
            skipped: 0,
            items: [
                WalletCaptureBatchItemResponse(
                    index: 0,
                    status: "created",
                    message: "Transaction saved",
                    transactionId: "tx-1"
                ),
                WalletCaptureBatchItemResponse(
                    index: 1,
                    status: "duplicate",
                    message: "Transaction already exists",
                    transactionId: "tx-2"
                ),
            ]
        )

        let removable = WalletCaptureBatchDrain.removableIds(
            pending: pending,
            batchResponse: response
        )

        XCTAssertEqual(removable, Set(["a", "b"]))
    }

    func testBatchDrainKeepsSkippedItems() {
        let pending = [
            PendingWalletCapture(
                id: "skip-me",
                idempotencyKey: "k1",
                payload: WalletCapturePayload(
                    name: nil,
                    merchant: nil,
                    amount: "bad",
                    date: "bad",
                    location: nil
                ),
                createdAt: Date(),
                attempts: 0,
                lastError: nil
            ),
        ]

        let response = WalletCaptureBatchResponse(
            total: 1,
            created: 0,
            duplicates: 0,
            skipped: 1,
            items: [
                WalletCaptureBatchItemResponse(
                    index: 0,
                    status: "skipped",
                    message: "Invalid amount",
                    transactionId: nil
                ),
            ]
        )

        let removable = WalletCaptureBatchDrain.removableIds(
            pending: pending,
            batchResponse: response
        )
        let failures = WalletCaptureBatchDrain.failedIds(
            pending: pending,
            batchResponse: response
        )

        XCTAssertTrue(removable.isEmpty)
        XCTAssertEqual(failures.count, 1)
        XCTAssertEqual(failures.first?.id, "skip-me")
    }

    func testQueueStoreEnqueueAndRemove() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        let store = WalletCaptureQueueStore(storageDirectory: tempDir)
        let payload = WalletCapturePayload(
            name: "Amex",
            merchant: "Coffee Shop",
            amount: "4.50",
            date: "June 27, 2026 at 8:00:00 AM EDT",
            location: nil
        )

        let capture = try store.enqueue(idempotencyKey: "key-1", payload: payload, id: "capture-1")
        XCTAssertEqual(store.pendingCount(), 1)
        XCTAssertEqual(capture.id, "capture-1")

        store.remove(ids: ["capture-1"])
        XCTAssertEqual(store.pendingCount(), 0)
    }

    func testIntentResolverBuildsPayloadFromWalletFields() {
        let payload = WalletCaptureIntentResolver.resolve(
            amount: "$12.34",
            merchant: "Coffee Shop",
            name: "Visa",
            card: nil,
            date: "January 15, 2026 at 3:45:12 PM EST",
            location: "123 Main St"
        )

        XCTAssertNotNil(payload)
        XCTAssertEqual(payload?.amount, "12.34")
        XCTAssertEqual(payload?.merchant, "Coffee Shop")
        XCTAssertEqual(payload?.name, "Visa")
        XCTAssertEqual(payload?.location, "123 Main St")
    }

    func testIntentResolverFallsBackToCardName() {
        let payload = WalletCaptureIntentResolver.resolve(
            amount: "4.50",
            merchant: "Target",
            name: nil,
            card: "Amex",
            date: nil,
            location: nil
        )

        XCTAssertEqual(payload?.name, "Amex")
        XCTAssertFalse(payload?.date.isEmpty ?? true)
    }

    func testIntentResolverRejectsMissingAmount() {
        let payload = WalletCaptureIntentResolver.resolve(
            amount: nil,
            merchant: "Store",
            name: "Visa",
            card: nil,
            date: nil,
            location: nil
        )

        XCTAssertNil(payload)
    }

    func testPayloadRequiresMerchantOrName() {
        let invalid = WalletCapturePayload(
            name: nil,
            merchant: nil,
            amount: "1.00",
            date: "today",
            location: nil
        )
        XCTAssertFalse(invalid.hasMerchantOrName)

        let valid = WalletCapturePayload(
            name: nil,
            merchant: "Store",
            amount: "1.00",
            date: "today",
            location: nil
        )
        XCTAssertTrue(valid.hasMerchantOrName)
    }
}
