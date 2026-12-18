import SwiftData
import SwiftUI

@main
struct WorksWithoutSignalApp: App {
    private let store = Result {
        let environment = ProcessInfo.processInfo.environment
        let testStore = environment["VISIT_TEST_STORE"]
        // Hosted unit tests must not resume sync in the normal app store.
        let unitTestHost = testStore == nil && environment["XCTestConfigurationFilePath"] != nil
        let config = ModelConfiguration(testStore ?? "Visits", isStoredInMemoryOnly: unitTestHost)
        return try ModelContainer(for: Visit.self, configurations: config)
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
