import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Topset's own Apple Health screen before iOS asks, once the first workout is
/// done and there is something to save: what it saves, what it reads and why,
/// so the system sheet's switches make sense. Its one button always leads to
/// iOS's sheet, where the lifter turns off anything they don't want. It is
/// shown once; Health can be connected later from You › Health and wearables.
public struct HealthPrimerScreen: View {
    private let athlete: Athlete
    private let request: @MainActor @Sendable () async -> Void
    private let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var gate = PromptGate()

    /// - Parameters:
    ///   - request: shows Health's own sheet and returns once it's answered.
    ///   - onDone: closes this page.
    public init(
        athlete: Athlete, request: @escaping @MainActor @Sendable () async -> Void, onDone: @escaping () -> Void
    ) {
        self.athlete = athlete
        self.request = request
        self.onDone = onDone
    }

    public var body: some View {
        SetupScaffold(
            title: "Save workouts to Health",
            subtitle: "They count in Fitness, and your sleep shows on Today.",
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
                    "Resting heart rate", detail: "Latest reading, in You › Health and wearables", systemImage: "heart")
                PrimerRow("HRV", detail: "Against your usual, in Your progress", systemImage: "waveform.path.ecg")
                PrimerRow("Sleep", detail: "Against your usual, on Today", systemImage: "bed.double")
                PrimerRow("Steps", detail: "By day, month and year, on Cardio", systemImage: "shoeprints.fill")
            } header: {
                SectionLabel("Topset reads")
            } footer: {
                Text("Your AI sees health data only if you turn on Health for that connection.")
            }
        }
        // Put away with a swipe, it isn't shown again.
        .onAppear(perform: markAsked)
    }

    private func markAsked() {
        let profile = Profile(context: context)
        profile.preferences(of: athlete).askedForHealth = true
        profile.save()
    }

    private func allow() {
        Task {
            await gate.run {
                await request()
                onDone()
            }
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
