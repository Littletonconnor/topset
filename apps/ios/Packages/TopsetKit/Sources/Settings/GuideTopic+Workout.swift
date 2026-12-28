import DesignSystem
import Foundation
import Training

extension GuideTopic {
    static func workout(effort: EffortScale?) -> [GuideTopic] {
        [logSet] + (effort.map { [rate($0)] } ?? []) + sets + lifts
    }

    private static let logSet = GuideTopic(
        id: "log-set", symbol: "checkmark", lift: "barbell-bench-press", title: "Log a set",
        text: "Tap ✓. The weight and reps are already filled in, and rest starts for you.",
        place: "The set card", picture: .setCard)

    private static func rate(_ effort: EffortScale) -> GuideTopic {
        GuideTopic(
            id: "rate-set", symbol: "gauge.with.dots.needle.67percent", lift: "back-squat", title: "Rate a set",
            text: effort == .repsLeft
                ? "Pick how many good reps you had left. A set that was much easier or harder than planned changes the weight of the sets after it."
                : "Pick the RPE. A set that was much easier or harder than planned changes the weight of the sets after it.",
            place: effort == .repsLeft ? "A logged set › Add reps left" : "A logged set › Add RPE",
            picture: .rating(repsLeft: effort == .repsLeft))
    }

    private static var sets: [GuideTopic] {
        [
            GuideTopic(
                id: "fix-set", symbol: "square.and.pencil", lift: "dumbbell-curl", title: "Fix a set",
                text: "Touch and hold a set to change its weight and reps, mark it not done, or delete it.",
                place: "Any set in the list",
                picture: .rows([
                    GuideRow(lead: .symbol("slider.horizontal.3"), title: "Change weight and reps"),
                    GuideRow(lead: .symbol("arrow.uturn.backward"), title: "Mark as not done"),
                    GuideRow(lead: .symbol("trash"), title: "Delete set"),
                ])),
            GuideTopic(
                id: "rest", symbol: "timer", lift: "kettlebell-swing", title: "Rest between sets",
                text: "Tap the rest bar to add or take off 15 seconds. Skip rest ends it early.",
                place: "The bar under your sets", picture: .restBar),
            GuideTopic(
                id: "warm-up", symbol: "flame", lift: "goblet-squat", title: "Warm up",
                text: "Warm-up sets climb to your working weight in steps. They don't count toward your totals.",
                place: "You › Weights, rest and effort",
                picture: .rows([
                    GuideRow(
                        lead: .set("W1"), title: "\(GuidePicture.load(lb: 45, kg: 20)) × 8", trail: .check),
                    GuideRow(
                        lead: .set("W2"), title: "\(GuidePicture.load(lb: 95, kg: 40)) × 5", trail: .check),
                    GuideRow(
                        lead: .set("1"), title: "\(GuidePicture.load(lb: 135, kg: 60)) × 10", trail: .toDo),
                ])),
        ]
    }

    private static var lifts: [GuideTopic] {
        [
            GuideTopic(
                id: "order", symbol: "arrow.up.arrow.down", lift: "box-jump", title: "Change the order",
                text: "Tap a lift at the top to jump to it. Touch and hold, then drag, to move it.",
                place: "The row of lifts at the top",
                picture: .liftStrip(["barbell-bench-press", "bent-over-dumbbell-row", "back-squat", "deadlift"])),
            GuideTopic(
                id: "swap", symbol: "arrow.left.arrow.right", lift: "dumbbell-bench-press",
                title: "Swap or remove a lift",
                text:
                    "Swap keeps your sets and reps and picks a lift for the same muscles. Choose today only, or from now on.",
                place: "⋯ › Swap",
                picture: .rows([
                    GuideRow(
                        lead: .lift("barbell-bench-press"), title: "Bench Press", detail: "Today's lift"),
                    GuideRow(
                        lead: .lift("dumbbell-bench-press"), title: "Dumbbell Bench Press",
                        detail: "Same muscles", trail: .check),
                ])),
            GuideTopic(
                id: "hurts", symbol: "bandage", lift: "overhead-press", title: "When a lift hurts",
                text:
                    "Say where it hurts to get a lift that spares it today. Next time yours starts lighter and builds back up.",
                place: "⋯ › This hurts",
                picture: .rows([
                    GuideRow(lead: .symbol("bandage"), title: "Shoulder", trail: .check),
                    GuideRow(title: "Elbow"),
                    GuideRow(title: "Wrist"),
                ])),
            GuideTopic(
                id: "supersets", symbol: "link", lift: "lat-pulldown", title: "Supersets and drop sets",
                text:
                    "Pair two lifts to go back and forth between them, or pick drop sets, rest-pause or myo-reps for one lift.",
                place: "⋯ › Sets…",
                picture: .rows([
                    GuideRow(lead: .symbol("link"), title: "Superset with…"),
                    GuideRow(title: "Straight sets", trail: .check),
                    GuideRow(title: "Rest-pause"),
                    GuideRow(title: "Myo-reps"),
                    GuideRow(title: "Drop set"),
                ])),
            GuideTopic(
                id: "lock-screen", symbol: "lock", lift: "overhead-press", title: "Log from the Lock Screen",
                text:
                    "During a workout, your next set sits on the Lock Screen. Tap its ✓ and it's logged, with the phone still locked.",
                place: "Lock Screen, during a workout", picture: .lockScreen),
            GuideTopic(
                id: "siri", symbol: "mic", lift: "dumbbell-lateral-raise", title: "Log with Siri",
                text:
                    "Say “Log my set in Topset” with the bar still in front of you. “Start my rest in Topset” works too.",
                place: "Siri, or the Action button",
                picture: .spoken(["Log my set in Topset", "Start my rest in Topset"])),
            GuideTopic(
                id: "how-to", symbol: "book", lift: "barbell-bench-press", title: "Learn how to do a lift",
                text: "Watch the lift, then read short cues in the order of the rep, before your first set.",
                place: "⋯ › How to do it", picture: .rows(cues)),
        ]
    }

    /// The bench's first cues, as How to do it shows them.
    private static var cues: [GuideRow] {
        let steps = LiftGuide.of("barbell-bench-press")?.cues ?? []
        return steps.prefix(3).enumerated().map { index, step in
            GuideRow(lead: .step(index + 1), title: "\(step.cue)", detail: "\(step.phase)")
        }
    }
}
