import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Topset's own notifications screen before iOS asks: the few kinds it sends
/// and when. "Not now" never nags; iOS is asked again the first time a rest
/// timer runs with the app in the background.
struct NotificationsPrimerScreen: View {
    let athlete: Athlete
    let request: @MainActor @Sendable () async -> Bool
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    /// Set while iOS's prompt is up, so a second tap can't advance twice.
    @State private var asking = false

    var body: some View {
        SetupScaffold(
            title: "Only the useful nudges",
            subtitle: "Topset sends a few kinds of notification, and nothing promotional.",
            primary: "Turn on notifications",
            footnote: "iOS asks next. Change any time in You › Notifications.",
            secondary: "Not now",
            onSecondary: onDone,
            onPrimary: allow
        ) {
            Section {
                PrimerRow("Rest done", detail: "When you've left the app mid-rest", systemImage: "timer")
                PrimerRow("Drafts to review", detail: "When your AI proposes something", systemImage: "sparkles")
                PrimerRow("Workout reminders", detail: "Off until you set a time", systemImage: "bell")
            }
        }
    }

    private func allow() {
        guard !asking else { return }
        asking = true
        Task {
            _ = await request()
            let profile = Profile(context: context)
            profile.preferences(of: athlete).askedForNotifications = true
            profile.save()
            onDone()
        }
    }
}
