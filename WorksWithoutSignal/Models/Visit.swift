import Foundation
import SwiftData

enum Outcome: String, Codable, CaseIterable {
    case completed = "Completed"
    case closed = "Shop Closed"
    case followUp = "Follow-up Needed"
}

enum SyncState: String, Codable {
    case pending = "Pending"
    case syncing = "Syncing"
    case failed = "Failed"
    case synced = "Synced"
}

@Model
final class Visit {
    @Attribute(.unique) var id: UUID
    var shopName: String
    var outcome: Outcome
    var note: String?
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date
    var state: SyncState
    var attemptCount: Int
    var nextRetryAt: Date?

    init(shopName: String, outcome: Outcome, note: String? = nil, createdAt: Date = .now) {
        id = UUID()
        self.shopName = shopName
        self.outcome = outcome
        self.note = note
        self.createdAt = createdAt
        state = .pending
        attemptCount = 0
    }
}
