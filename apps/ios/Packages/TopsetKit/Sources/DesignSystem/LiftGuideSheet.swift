import SwiftUI

/// How to do it, from a lift's ⋯ mid-workout or its own page: the lift's
/// drawing and muscles, then its cues and tips. Opens at half height so the workout
/// stays in view. Explains only, so it has a close button and no Done.
public struct LiftGuideSheet: View {
    private let exerciseID: String
    private let name: String
    private let muscles: String
    private let helpers: String
    /// How many times the lifter has been asked to do the lift again.
    @State private var replays = 0
    /// The cue the lifter is on, by its phase.
    @State private var cue: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.practice) private var practice

    /// - Parameters:
    ///   - muscles: what the lift trains, "Chest".
    ///   - helpers: what else works, "Front delts, triceps"; empty when nothing does.
    public init(exerciseID: String, name: String, muscles: String, helpers: String) {
        self.exerciseID = exerciseID
        self.name = name
        self.muscles = muscles
        self.helpers = helpers
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    header
                    if let guide = LiftGuide.of(exerciseID) { LiftGuideView(guide, cue: cue) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .aboveGuideCard()
            // Solid under the title and ✕, so the lift's name never blurs behind them.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .navigationTitle("How to do it")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .practiceSpot(.howToSheet)
        .guideCardInSheet()
        // The guide's card covers the foot of the sheet, so half height would leave nothing to read.
        .presentationDetents(practice == nil ? [.medium, .large] : [.large])
        .presentationDragIndicator(.visible)
    }

    /// The lifter does the lift as the sheet opens, and again on a tap.
    @ViewBuilder private var header: some View {
        if let play {
            Button {
                replays += 1
            } label: {
                card(.moving).playing(play)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Plays the lift again")
        } else {
            card(.card)
        }
    }

    private func card(_ size: SceneSize) -> SceneCard<EmptyView> {
        SceneCard(
            exerciseID, title: Text(verbatim: name),
            detail: Text(
                verbatim: helpers.isEmpty ? muscles : String(localized: "\(muscles). Also \(helpers.lowercased())")),
            size: size)
    }

    /// Nil when the lift has no movement drawn, with Reduce Motion on, and at
    /// the largest text sizes, where the card has no picture.
    private var play: LiftPlay? {
        guard !reduceMotion, !typeSize.isAccessibilitySize, let motion = LiftMotion.of(exerciseID) else { return nil }
        return LiftPlay(motion: motion, cues: phases, replays: replays) { cue = $0 }
    }

    private var phases: [String] { LiftGuide.of(exerciseID)?.cues.map(\.phase) ?? [] }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        LiftGuideSheet(
            exerciseID: "barbell-bench-press", name: "Barbell Bench Press", muscles: "Chest",
            helpers: "Front delts, triceps")
    }
}
