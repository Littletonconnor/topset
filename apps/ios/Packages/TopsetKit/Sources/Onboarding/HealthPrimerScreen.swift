import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Topset's own Apple Health screen before iOS asks: what it saves, what it
/// reads and why, so the system sheet's switches make sense. "Not now" never
/// nags; Health can be turned on later from You › Apple Health.
struct HealthPrimerScreen: View {
    let athlete: Athlete
    let request: @MainActor @Sendable () async -> Void
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    /// Set while iOS's prompt is up, so a second tap can't advance twice.
    @State private var asking = false

    var body: some View {
        SetupScaffold(
            title: "Connect Apple Health",
            subtitle: "Your workouts count toward your Activity rings, and recovery data makes readiness smarter.",
            primary: "Continue",
            footnote: "iOS asks next. You choose each item.",
            secondary: "Not now",
            onSecondary: onDone,
            onPrimary: allow
        ) {
            Section(label: "Topset saves") {
                PrimerRow(
                    "Workouts", detail: "Strength training, time and calories",
                    systemImage: "figure.strengthtraining.traditional")
            }
            Section {
                PrimerRow("Bodyweight", detail: "For pull-ups, dips and push-ups", systemImage: "scalemass")
                PrimerRow("Resting heart rate and HRV", detail: "For readiness", systemImage: "heart")
                PrimerRow("Sleep", detail: "For readiness", systemImage: "bed.double")
            } header: {
                SectionLabel("Topset reads")
            } footer: {
                Text("Your AI never sees health data unless you turn on Health for that connection.")
            }
        }
    }

    private func allow() {
        guard !asking else { return }
        asking = true
        Task {
            await request()
            let profile = Profile(context: context)
            profile.preferences(of: athlete).askedForHealth = true
            profile.save()
            onDone()
        }
    }
}

/// A line in a primer: an icon, what, and why.
struct PrimerRow: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let systemImage: String

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey, systemImage: String) {
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
    }

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        } icon: {
            Image(systemName: systemImage).foregroundStyle(Palette.accentText)
        }
        .padding(.vertical, 2)
    }
}
