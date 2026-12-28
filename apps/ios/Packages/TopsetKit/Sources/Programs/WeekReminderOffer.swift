import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The week page's one-time offer to say when a week is ready, once two full
/// weeks of training are behind the lifter and it's still off. Showing it is
/// the offer: it never comes back, and You › Notifications keeps the switch.
struct WeekReminderOffer: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @AppStorage("weeklySummary.offered") private var offered = false
    /// Decided once as the page opens, so marking it offered doesn't hide it.
    @State private var showing = false
    /// Where the offer stands after Turn on.
    enum Answer { case asking, on, notificationsOff }
    @State private var answer = Answer.asking

    var body: some View {
        // Always there, so it can decide as the page opens.
        VStack(spacing: 0) {
            if showing {
                Notice(.info, systemImage: "bell", title: Text(title), detail: Text(detail)) {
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
        case .on: "You’ll hear when it’s ready"
        case .notificationsOff: "Notifications are off"
        case .asking: "Hear when your week is ready"
        }
    }

    private var detail: LocalizedStringKey {
        switch answer {
        case .on: "At 6 PM on your week’s last day."
        case .notificationsOff: "Turn them on in iOS Settings, then switch on Your week in You › Notifications."
        case .asking: "One quiet notification, on your week’s last day."
        }
    }
}
