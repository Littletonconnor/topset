import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Your block: what a new block is for, as native menus filled in from the
/// profile. The prompt for the lifter's AI is written from them.
struct BlockSection: View {
    @Binding var block: BlockChoices
    let experience: Experience

    var body: some View {
        TitledSection("Your program") {
            VStack(alignment: .leading, spacing: Space.s2) {
                PageRows {
                    PageMenu("Goal", value: Self.name(block.goal), selection: $block.goal) {
                        ForEach([Goal.muscle, .strength, .general], id: \.self) {
                            Text(verbatim: Self.name($0)).tag($0)
                        }
                    }
                    FocusMenu(block: $block)
                    ToggleStrip(
                        items: Weekday.allCases, selected: block.weekdays, minimum: 1,
                        letter: { String($0.short.prefix(1)) }, name: { $0.name }
                    ) { block.weekdays = $0.sorted() }
                    .inFixedShape()
                    PageMenu(
                        "Workout length", value: Self.length(block.sessionMinutes), selection: $block.sessionMinutes
                    ) {
                        ForEach([nil] + BlockChoices.minuteOptions, id: \.self) {
                            Text(verbatim: Self.length($0)).tag($0)
                        }
                    }
                    PageMenu("Length", value: Self.weeks(block.weeks), selection: $block.weeks) {
                        ForEach(BlockChoices.weekOptions, id: \.self) { Text(verbatim: Self.weeks($0)).tag($0) }
                    }
                    PageMenu("Exercises", value: Self.name(block.exercises), selection: $block.exercises) {
                        ForEach([BlockChoices.Exercises.keep, .fresh], id: \.self) {
                            Text(verbatim: Self.name($0)).tag($0)
                        }
                    }
                }
                Text(verbatim: Self.footer(block, experience: experience))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s4)
            }
        }
        .cue(.selection, trigger: block)
    }

    private static func name(_ goal: Goal) -> String {
        switch goal {
        case .muscle: String(localized: "Build muscle")
        case .strength: String(localized: "Get stronger")
        case .general: String(localized: "General fitness")
        }
    }

    private static func name(_ exercises: BlockChoices.Exercises) -> String {
        switch exercises {
        case .keep: String(localized: "Keep my main lifts")
        case .fresh: String(localized: "Fresh start")
        }
    }

    private static func length(_ minutes: Int?) -> String {
        minutes.map { String(localized: "\($0) min") } ?? String(localized: "No limit")
    }

    private static func weeks(_ count: Int) -> String {
        count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
    }

    /// What the choices add up to: the sets each muscle starts at, and the deload.
    static func footer(_ block: BlockChoices, experience: Experience) -> String {
        let start = ProgramAsk(experience: experience, block: block).startingSets
        let deload = String(localized: "Week \(block.weeks) is a deload to clear fatigue.")
        guard let names = block.focusText else {
            return String(
                localized: "Each muscle starts at \(start) sets a week and adds sets as its lifts progress. ")
                + deload
        }
        let focused = start + BlockChoices.focusSets
        // A target, not a promise: a muscle trained in one or two slots can land under it.
        let focus = String(
            localized: "\(names): trained first in their workouts, aiming for \(focused) sets a week. ")
        return focus + String(localized: "The rest start at \(start). ") + deload
    }
}
