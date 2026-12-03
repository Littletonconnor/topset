import DesignSystem
import SwiftUI

/// The History tab: a calendar of past workouts.
public struct HistoryScreen: View {
    public init() {}

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No workouts yet", systemImage: "calendar")
            } description: {
                Text("Every workout you finish lands on this calendar.")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .navigationTitle("Calendar")
        }
    }
}

#Preview {
    HistoryScreen()
}
