import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Topset's own notifications screen before iOS asks: the few kinds it sends
/// and when. Its one button always leads to iOS's prompt, where the lifter
/// can say no; iOS is asked again the first time a rest timer runs with the
/// app in the background.
struct NotificationsPrimerScreen: View {
    let athlete: Athlete
    let request: @MainActor @Sendable () async -> Bool
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    /// Set while iOS's prompt is up, so a second tap can't advance twice.
    @State private var asking = false

    var body: some View {
        SetupScaffold(
            title: "Reminders and drafts",
            subtitle: "Choose each one later in You › Notifications.",
            scene: "box-jump",
            primary: "Continue",
            footnote: "iOS asks next.",
            onPrimary: allow
        ) {
            Section {
                PrimerRow("Workout reminders", detail: "Off until you set a time", systemImage: "bell")
                PrimerRow("Drafts to review", detail: "When your AI proposes something", systemImage: "sparkles")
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
