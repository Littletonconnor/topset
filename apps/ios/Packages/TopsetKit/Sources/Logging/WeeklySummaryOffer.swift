import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Workout complete's one-time offer of the Sunday summary, once two full
/// weeks of training are behind the lifter and it's still off. Showing it is
/// the offer: it never comes back, and You › Notifications keeps the switch.
struct WeeklySummaryOffer: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @AppStorage("weeklySummary.offered") private var offered = false
    /// Decided once as the screen opens, so marking it offered doesn't hide it.
    @State private var showing = false
    /// Where the offer stands after Turn on.
    enum Answer { case asking, on, notificationsOff }
    @State private var answer = Answer.asking

    var body: some View {
        Group {
            if showing {
                Notice(.info, systemImage: "calendar", title: Text(title), detail: Text(detail)) {
                    if answer == .asking {
                        Button("Turn on") {
                            Task {
                                let on = await WeeklySummary.turnOn(in: context, permissions: permissions)
                                answer = on ? .on : .notificationsOff
                            }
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

    private var title: LocalizedStringKey {
        switch answer {
        case .on: "Weekly summary on"
        case .notificationsOff: "Notifications are off"
        case .asking: "Your week, every Sunday"
        }
    }

    private var detail: LocalizedStringKey {
        switch answer {
        case .on: "It arrives Sunday at 6 PM."
        case .notificationsOff: "Turn them on in iOS Settings, then switch on Weekly summary in You › Notifications."
        case .asking: "One quiet notification with the week's workouts and sets."
        }
    }
}
