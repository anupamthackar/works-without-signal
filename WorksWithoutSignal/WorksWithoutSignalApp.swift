import SwiftData
import SwiftUI

@main
struct WorksWithoutSignalApp: App {
    private let store = Result {
        let name = ProcessInfo.processInfo.environment["VISIT_TEST_STORE"] ?? "Visits"
        return try ModelContainer(for: Visit.self, configurations: ModelConfiguration(name))
    }

    var body: some Scene {
        WindowGroup {
            switch store {
            case .success(let container):
                TodaysVisitsView()
                    .modelContainer(container)
                    .tint(.indigo)
            case .failure:
                ContentUnavailableView("Can’t open visits", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text("Check available storage and reopen Visit Log."))
            }
        }
    }
}
