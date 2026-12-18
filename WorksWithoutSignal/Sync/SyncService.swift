import Foundation
import SwiftData

@MainActor
final class SyncService {
    private let now: () -> Date
    private let send: (UUID, Int) async throws -> Void

    init(now: @escaping () -> Date = Date.init, send: @escaping (UUID, Int) async throws -> Void) {
        self.now = now
        self.send = send
    }

    // A syncing record without a live request was interrupted on a previous run.
    private var inFlight: Set<UUID> = []

    func processDue(in context: ModelContext) async throws {
        let visits = try context.fetch(FetchDescriptor<Visit>())
        for visit in visits where visit.state != .synced {
            try Task.checkCancellation()
            if visit.state == .failed, let retry = visit.nextRetryAt, retry > now() { continue }
            try await attempt(visit, in: context)
        }
    }

    func retryNow(_ visit: Visit, in context: ModelContext) async throws {
        guard visit.state == .failed else { return }
        try await attempt(visit, in: context)
    }

    private func attempt(_ visit: Visit, in context: ModelContext) async throws {
        let id = visit.id
        guard inFlight.insert(id).inserted else { return }
        defer { inFlight.remove(id) }

        visit.state = .syncing
        visit.nextRetryAt = nil
        visit.attemptCount += 1
        try persist(context)

        do {
            try await send(id, visit.attemptCount)
            visit.state = .synced
        } catch {
            visit.state = .failed
            let delays: [TimeInterval] = [15, 30, 60]
            let delay = delays[min(visit.attemptCount, delays.count) - 1]
            visit.nextRetryAt = now().addingTimeInterval(delay)
        }
        try persist(context)
    }

    private func persist(_ context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
