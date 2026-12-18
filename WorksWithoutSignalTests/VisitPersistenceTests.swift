import SwiftData
import XCTest
import UIKit
@testable import WorksWithoutSignal

final class VisitPersistenceTests: XCTestCase {
    @MainActor
    func testIncompleteFormDoesNotInsertVisit() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let store = try ModelContainer(for: Visit.self, configurations: config)
        let form = VisitViewModel()
        form.shop = "Example"
        XCTAssertThrowsError(try form.save(in: store.mainContext))
        form.outcome = .completed
        form.shop = "   "
        XCTAssertThrowsError(try form.save(in: store.mainContext))
        XCTAssertEqual(try store.mainContext.fetchCount(FetchDescriptor<Visit>()), 0)
    }

    @MainActor
    func testPhotoAndNoteAreOptional() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let store = try ModelContainer(for: Visit.self, configurations: config)
        let form = VisitViewModel()
        form.shop = "Example"
        form.outcome = .completed
        try form.save(in: store.mainContext)
        let visit = try XCTUnwrap(store.mainContext.fetch(FetchDescriptor<Visit>()).first)
        XCTAssertNil(visit.photo)
        XCTAssertNil(visit.note)
    }

    @MainActor
    func testVisitSurvivesReopeningDiskStore() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        func open() throws -> ModelContainer {
            let config = ModelConfiguration(url: directory.appending(path: "Visits.store"))
            return try ModelContainer(for: Visit.self, configurations: config)
        }

        let original = UIGraphicsImageRenderer(size: CGSize(width: 800, height: 300)).pngData { renderer in
            UIColor.blue.setFill()
            renderer.fill(CGRect(x: 0, y: 0, width: 800, height: 300))
        }
        let photo = try XCTUnwrap(ShopPhoto.jpeg(from: original))
        XCTAssertLessThanOrEqual(try XCTUnwrap(UIImage(data: photo)?.size.width), 1200)
        XCTAssertNil(ShopPhoto.jpeg(from: Data([1, 2, 3])))
        let id: UUID
        let retry = Date(timeIntervalSince1970: 2_000_000_000)
        do {
            let store = try open()
            let form = VisitViewModel()
            form.shop = "  Example Shop  "
            form.outcome = .closed
            form.photo = photo
            form.note = "Back tomorrow"
            try form.save(in: store.mainContext)
            let visit = try XCTUnwrap(store.mainContext.fetch(FetchDescriptor<Visit>()).first)
            id = visit.id
            XCTAssertEqual(visit.state, .pending)
            visit.state = .failed
            visit.attemptCount = 1
            visit.nextRetryAt = retry
            try store.mainContext.save()
        }

        let reopened = try open()
        let visits = try reopened.mainContext.fetch(FetchDescriptor<Visit>())
        XCTAssertEqual(visits.count, 1)
        let visit = try XCTUnwrap(visits.first)
        XCTAssertEqual(visit.id, id)
        XCTAssertEqual(visit.photo, photo)
        XCTAssertEqual(visit.shopName, "Example Shop")
        XCTAssertEqual(visit.outcome, .closed)
        XCTAssertEqual(visit.note, "Back tomorrow")
        XCTAssertEqual(visit.state, .failed)
        XCTAssertEqual(visit.attemptCount, 1)
        XCTAssertEqual(visit.nextRetryAt, retry)
    }
}
