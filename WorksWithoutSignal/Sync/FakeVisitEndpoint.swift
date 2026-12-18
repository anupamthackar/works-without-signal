import Foundation

enum FakeVisitEndpoint {
    static func send(id: UUID, attempt: Int) async throws {
        if attempt == 1 { throw URLError(.notConnectedToInternet) }
    }
}
