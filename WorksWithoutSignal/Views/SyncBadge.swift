import SwiftUI

struct SyncBadge: View {
    let state: SyncState

    private var color: Color {
        switch state {
        case .pending: .secondary
        case .syncing: .indigo
        case .failed: .red
        case .synced: .green
        }
    }

    var body: some View {
        Text(state.rawValue)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.15), in: Capsule())
    }
}
