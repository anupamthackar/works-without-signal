import SwiftData
import SwiftUI

struct TodaysVisitsView: View {
    @Query(sort: \Visit.createdAt, order: .reverse) private var visits: [Visit]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @State private var sync = SyncService { id, attempt in
        try await Task.sleep(for: .milliseconds(750))
        try await FakeVisitEndpoint.send(id: id, attempt: attempt)
    }
    @State private var storageError = false
    @State private var logging = false

    // Only the list is scoped to today. Yesterday’s failures still need a timer.
    private var nextRetry: Date? {
        guard phase == .active else { return nil }
        return visits.compactMap(\.nextRetryAt).min()
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: Calendar.current.startOfDay(for: .now), by: 60)) { timeline in
                let today = visits.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: timeline.date) }
                List {
                    Section(timeline.date.formatted(.dateTime.weekday(.wide).month(.wide).day())) {
                        ForEach(today) { visit in
                            visitRow(visit)
                        }
                    }
                }
                .overlay {
                    if today.isEmpty {
                        ContentUnavailableView("No visits yet", systemImage: "storefront",
                                               description: Text("Log your first visit, even without signal."))
                    }
                }
            }
            .navigationTitle("Today’s Visits")
            .safeAreaInset(edge: .bottom) {
                Button { logging = true } label: {
                    Label("Log Visit", systemImage: "plus").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
                .background(.bar)
            }
            .sheet(isPresented: $logging, onDismiss: { runSync() }) { LogVisitView() }
            .onChange(of: phase, initial: true) { _, phase in
                if phase == .active { runSync() }
            }
            .task(id: nextRetry) {
                guard let nextRetry else { return }
                try? await Task.sleep(for: .seconds(max(0, nextRetry.timeIntervalSinceNow)))
                if !Task.isCancelled { runSync() }
            }
            .alert("Couldn’t update sync status", isPresented: $storageError) {
                Button("Try Again") { runSync() }
                Button("Close", role: .cancel) {}
            } message: {
                Text("Your saved visits are still on this device.")
            }
        }
    }

    private func runSync(retrying visit: Visit? = nil) {
        guard phase == .active else { return }
        Task {
            do {
                if let visit {
                    try await sync.retryNow(visit, in: context)
                } else {
                    try await sync.processDue(in: context)
                }
            } catch {
                storageError = true
            }
        }
    }

    private func visitRow(_ visit: Visit) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(visit.shopName).font(.headline)
                Spacer()
                Text(visit.createdAt, style: .time).font(.caption).foregroundStyle(.secondary)
            }
            Text(visit.outcome.rawValue).font(.subheadline)
            if let note = visit.note {
                Text(note).foregroundStyle(.secondary)
            }
            if let data = visit.photo, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 180)
                    .accessibilityLabel("Shop-front photo for \(visit.shopName)")
            }
            HStack {
                SyncBadge(state: visit.state)
                if visit.state == .failed {
                    Spacer()
                    Button("Retry Now") { runSync(retrying: visit) }
                        .buttonStyle(.borderless)
                }
            }
        }
        .padding(.vertical, 6)
    }
}
