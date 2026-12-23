import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Topset's own Apple Health screen before iOS asks: what it saves, what it
/// reads and why, so the system sheet's switches make sense. Its one button
/// always leads to iOS's sheet, where the lifter turns off anything they
/// don't want; Health can be changed later from You › Apple Health.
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
            subtitle: "Workouts save to Health. Sleep shows against your usual on Today.",
            scene: "outdoor-run",
            primary: "Continue",
            footnote: "iOS asks next. You choose each item.",
            onPrimary: allow
        ) {
            Section(label: "Topset saves") {
                PrimerRow(
                    "Workouts", detail: "Strength training and cardio, with time and distance",
                    systemImage: "figure.strengthtraining.traditional")
                PrimerRow("Body", detail: "The body weight, waist and body fat you log", systemImage: "scalemass")
            }
            Section {
                PrimerRow(
                    "Body", detail: "Body weight, waist and body fat, for pull-ups and your Body page",
                    systemImage: "scalemass")
                PrimerRow(
                    "Resting heart rate", detail: "Latest reading, in You › Apple Health", systemImage: "heart")
                PrimerRow("HRV", detail: "On the larger Sleep card", systemImage: "waveform.path.ecg")
                PrimerRow("Sleep", detail: "Against your usual, on Today", systemImage: "bed.double")
            } header: {
                SectionLabel("Topset reads")
            } footer: {
                Text("Your AI sees health data only if you turn on Health for that connection.")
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
