import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Setup's last step: a few taps find a ready-made program, the lifter builds
/// their own, or they start an empty workout and log the first set now. An AI
/// is offered only once one is connected.
struct FirstProgramScreen: View {
    let onChoose: (OnboardingResult) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @Query private var workouts: [Workout]

    init(onChoose: @escaping (OnboardingResult) -> Void) {
        self.onChoose = onChoose
        var one = WorkoutQuery.completed()
        one.fetchLimit = 1
        _workouts = Query(one)
    }

    /// Someone looking at the welcome again has a Today to go back to.
    private var hasTrained: Bool { !workouts.isEmpty }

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
                    detail: String(localized: "A few taps to a full program for your days and gym."),
                    badge: nil,
                    systemImage: "wand.and.stars"
                ) { onChoose(.buildForMe) }
                if !connections.isEmpty { askAI }
                OptionRow(
                    title: String(localized: "Build it yourself"),
                    detail: String(localized: "Pick your days, exercises, sets and reps."),
                    badge: nil,
                    systemImage: "square.and.pencil"
                ) { onChoose(.buildProgram) }
            }
            // At the largest text sizes a floating button would cover half of the choices.
            if typeSize.isAccessibilitySize {
                Section { skip }.listRowBackground(Color.clear).listRowInsets(EdgeInsets())
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if !typeSize.isAccessibilitySize {
                skip.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
        }
    }

    private var skip: some View {
        CardButton(hasTrained ? "Not now" : "Start an empty workout", .gray) {
            onChoose(hasTrained ? .home : .workout)
        }
    }

    private var askAI: some View {
        OptionRow(
            title: "Ask \(aiName)",
            detail: "Tell \(aiName) your goal. It drafts a program from your training and sends it here.",
            badge: String(localized: "Connected"),
            systemImage: "sparkles"
        ) { onChoose(.askAI) }
    }

    /// The connected AI's name.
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
                    .frame(width: 40, height: 40).inFixedShape()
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
