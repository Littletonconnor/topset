import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Workout complete's one-time offer of the Sunday summary, once two full
/// weeks of training are behind the lifter and it's still off. Showing it is
/// the offer: it never comes back, and You › Notifications keeps the switch.
struct WeeklySummaryOffer: View {
    @Environment(\.modelContext) private var context
    @AppStorage("weeklySummary.offered") private var offered = false
    /// Decided once as the screen opens, so marking it offered doesn't hide it.
    @State private var showing = false
    @State private var turnedOn = false

    var body: some View {
        Group {
            if showing {
                Notice(
                    .info, systemImage: "calendar",
                    title: Text(turnedOn ? "Weekly summary on" : "Your week, every Sunday"),
                    detail: Text(
                        turnedOn
                            ? "It arrives Sunday at 6 PM." : "One quiet notification with the week's workouts and sets."
                    )
                ) {
                    if !turnedOn {
                        Button("Turn on") {
                            turnedOn = true
                            Task { await WeeklySummary.turnOn(in: context) }
                        }
                        .buttonStyle(.pillProminent)
                    }
                }
                .padding(.horizontal, Space.s1)
            }
        }
        .onAppear {
            guard !offered, WeeklySummary.offerDue(in: context) else { return }
            showing = true
            offered = true
        }
    }
}
