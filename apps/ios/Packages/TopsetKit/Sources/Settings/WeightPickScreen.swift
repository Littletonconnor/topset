import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What should your weight do? Three ways, each a lifter on a trail that goes
/// that way, with the pace worked out from their own weight.
struct WeightPickScreen: View {
    /// The twelve weeks just finished, when this asks what comes next.
    let done: WeightTrailRead?
    /// The goal there is now, picked as the page opens.
    let now: WeightGoal?
    let onClose: () -> Void

    @Environment(\.modelContext) private var context
    @State private var picked: BodyDirection?
    @State private var choices: [Choice] = []

    struct Choice: Identifiable {
        let way: BodyDirection
        let target: BodyTarget
        var id: BodyDirection { way }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("What should your weight do?").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    if let done {
                        Text(verbatim: "\(WeightGoalText.done(done).title).").font(.topsetBody)
                            .foregroundStyle(Palette.ink2)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s2)
                ForEach(choices) { choice in
                    SceneChoice(
                        WeightGoalText.title(choice.way), detail: WeightGoalText.detail(choice.way, choice.target),
                        exerciseID: Self.lift(choice.way), isSelected: picked == choice.way,
                        slope: Self.slope(choice.way)
                    ) { picked = choice.way }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(String(localized: "Your weight"))
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            if let choice = choices.first(where: { $0.way == picked }) {
                PrimaryButton(WeightGoalText.button(choice.way, choice.target), detail: nil) { start(choice.way) }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .cue(.selection, trigger: picked)
        .onAppear(perform: load)
    }

    private func load() {
        guard choices.isEmpty else { return }
        let athlete = Profile(context: context).current()
        let weight = BodyQuery.bodyweight(in: context) ?? now?.startLb ?? 0
        choices = WeightGoal.choices(birthYear: athlete?.birthYear).map { way in
            Choice(way: way, target: BodyTarget(way, weightLb: weight, advanced: athlete?.experience == .advanced))
        }
        picked = Self.first(after: done?.goal.direction, now: now?.direction, goal: athlete?.goal)
    }

    /// The way picked as the page opens. After twelve weeks of losing, holding
    /// for a while comes next; a lifter who wants muscle gains.
    static func first(after done: BodyDirection?, now: BodyDirection?, goal: Goal?) -> BodyDirection {
        if done == .lose { return .hold }
        return now ?? (goal == .muscle ? .gain : .hold)
    }

    private func start(_ way: BodyDirection) {
        WeightGoal.start(way, in: context)
        onClose()
    }

    private static func lift(_ way: BodyDirection) -> String {
        switch way {
        case .gain: "dumbbell-curl"
        case .hold: "back-squat"
        case .lose: "pull-up"
        }
    }

    private static func slope(_ way: BodyDirection) -> TrailSlope {
        switch way {
        case .gain: .up
        case .hold: .level
        case .lose: .down
        }
    }
}
