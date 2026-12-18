import SwiftData
import Foundation
import Observation

@MainActor @Observable
final class VisitViewModel {
    enum ValidationError: Error { case incomplete }
    var shop = ""
    var outcome: Outcome?
    var note = ""
    var name: String { shop.trimmingCharacters(in: .whitespacesAndNewlines) }

    func save(in context: ModelContext) throws {
        guard let outcome, !name.isEmpty else { throw ValidationError.incomplete }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        context.insert(Visit(shopName: name, outcome: outcome, note: trimmed.isEmpty ? nil : trimmed))
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
