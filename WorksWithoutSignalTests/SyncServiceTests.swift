import SwiftData
import XCTest
@testable import WorksWithoutSignal

@MainActor
final class SyncServiceTests: XCTestCase {
    private var store: ModelContainer?
    private var now = Date(timeIntervalSince1970: 1_800_000_000)

    private func fixture() throws -> (ModelContext, Visit) {
        let container = try ModelContainer(for: Visit.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = container
        let context = container.mainContext
        let visit = Visit(shopName: "Example", outcome: .completed, createdAt: now)
        context.insert(visit)
        try context.save()
        return (context, visit)
    }

    func testFailureWaitsUntilDueThenSucceeds() async throws {
        let (context, visit) = try fixture()
        let sync = SyncService(now: { self.now }, send: FakeVisitEndpoint.send)
        try await sync.processDue(in: context)
        XCTAssertEqual(visit.state, .failed)
        XCTAssertEqual(visit.nextRetryAt, now.addingTimeInterval(15))

        now.addTimeInterval(14)
        try await sync.processDue(in: context)
        XCTAssertEqual(visit.attemptCount, 1)
        now.addTimeInterval(1)
        try await sync.processDue(in: context)
        XCTAssertEqual(visit.state, .synced)
        XCTAssertEqual(visit.attemptCount, 2)
        XCTAssertNil(visit.nextRetryAt)
    }

    func testManualRetryBypassesDelay() async throws {
        let (context, visit) = try fixture()
        let sync = SyncService(now: { self.now }, send: FakeVisitEndpoint.send)
        try await sync.processDue(in: context)
        XCTAssertEqual(visit.state, .failed)
        try await sync.retryNow(visit, in: context)
        XCTAssertEqual(visit.state, .synced)
        XCTAssertEqual(visit.attemptCount, 2)
    }

    func testInterruptedVisitFromYesterdayIsRecovered() async throws {
        let (context, visit) = try fixture()
        visit.createdAt = now.addingTimeInterval(-86400)
        visit.state = .syncing
        visit.attemptCount = 1
        try context.save()
        let sync = SyncService(now: { self.now }, send: FakeVisitEndpoint.send)
        try await sync.processDue(in: context)
        XCTAssertEqual(visit.state, .synced)
        XCTAssertEqual(visit.attemptCount, 2)
    }

    func testBackoffIsCapped() async throws {
        let (context, visit) = try fixture()
        let sync = SyncService(now: { self.now }) { _, _ in throw URLError(.notConnectedToInternet) }
        for delay: TimeInterval in [15, 30, 60, 60] {
            try await sync.processDue(in: context)
            now.addTimeInterval(delay)
            XCTAssertEqual(visit.nextRetryAt, now)
        }
    }

    func testOverlappingTriggersSendOnlyOnce() async throws {
        let (context, visit) = try fixture()
        var sends = 0
        var sync: SyncService!
        defer { sync = nil }
        sync = SyncService(now: { self.now }) { _, _ in
            sends += 1
            XCTAssertEqual(visit.state, .syncing)
            if sends == 1 {
                try await sync.processDue(in: context)
                try await sync.retryNow(visit, in: context)
            }
        }
        try await sync.processDue(in: context)
        try await sync.processDue(in: context)
        XCTAssertEqual(sends, 1)
        XCTAssertEqual(visit.state, .synced)
    }
}
