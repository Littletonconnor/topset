import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Setup's last step: one more question finds a ready-made program for the
/// days and gym just given, the lifter builds it, their AI drafts it, or they skip ahead to log
/// a workout. One list, and an AI comes second only once it is connected.
struct FirstProgramScreen: View {
    let onChoose: (OnboardingResult) -> Void

    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]

    var body: some View {
        List {
            SetupTitle(
                title: Text("Your first program"),
                subtitle: Text("You review every program before it starts."),
                scene: "deadlift"
            )
            Section {
                OptionRow(
                    title: String(localized: "Find my program"),
                    detail: String(localized: "Say what you want most. Get a full program for your days and gym."),
                    badge: nil,
                    systemImage: "wand.and.stars"
                ) { onChoose(.buildForMe) }
                // An AI already connected is likely how they want to start.
                if !connections.isEmpty { askAI }
                OptionRow(
                    title: String(localized: "Build it yourself"),
                    detail: String(localized: "Pick your days, exercises, sets and reps."),
                    badge: nil,
                    systemImage: "square.and.pencil"
                ) { onChoose(.buildProgram) }
                if connections.isEmpty { askAI }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            Button("Skip and log a workout") { onChoose(.home) }
                .font(.topsetHeadline)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var askAI: some View {
        OptionRow(
            title: "Ask \(aiName)",
            detail: "Tell \(aiName) your goal. It drafts a program from your training and sends it here.",
            badge: connections.isEmpty ? nil : String(localized: "Connected"),
            systemImage: "sparkles"
        ) { onChoose(.askAI) }
    }

    /// The connected AI's name, else "your AI".
    private var aiName: String {
        connections.first?.displayName ?? String(localized: "your AI")
    }
}

/// One way to start: an icon, what it is, and what happens.
private struct OptionRow: View {
    let title: String
    let detail: String
    let badge: String?
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                Image(systemName: systemImage)
                    .font(.topsetSymbolCard)
                    .foregroundStyle(Palette.accentText)
                    .frame(width: 40, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s1) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Space.s2) { heading }
                        VStack(alignment: .leading, spacing: 2) { heading }
                    }
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.vertical, Space.s2)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var heading: some View {
        Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
        if let badge { Badge(verbatim: badge) }
    }
}
