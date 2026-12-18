import SwiftUI
import SwiftData

struct TodaysVisitsView: View {
    @Query(sort: \Visit.createdAt, order: .reverse) private var visits: [Visit]
    @State private var logging = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 30)) { timeline in
                let today = visits.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: timeline.date) }
                List {
                    Section(timeline.date.formatted(.dateTime.weekday(.wide).month(.wide).day())) {
                        ForEach(today) { visit in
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
                            }
                            .padding(.vertical, 6)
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
            .sheet(isPresented: $logging) { LogVisitView() }
        }
    }
}
