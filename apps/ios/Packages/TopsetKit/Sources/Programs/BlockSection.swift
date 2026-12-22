import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Your block: what a new block is for, as native menus filled in from the
/// profile. Ask your AI and Build it for me show the same rows, so a lifter
/// with no AI gets the same targeted block from Topset's own rules.
struct BlockSection: View {
    @Binding var block: BlockChoices
    let experience: Experience

    var body: some View {
        Section {
            Picker("Goal", selection: $block.goal) {
                Text("Build muscle").tag(Goal.muscle)
                Text("Get stronger").tag(Goal.strength)
                Text("General fitness").tag(Goal.general)
            }
            .listRowBackground(Palette.surface1)
            focusMenu
            ToggleStrip(
                items: Weekday.allCases, selected: block.weekdays, minimum: 1,
                letter: { String($0.short.prefix(1)) }, name: { $0.name }
            ) { block.weekdays = $0.sorted() }
            .inFixedShape()
            .listRowBackground(Palette.surface1)
            Picker("Workout length", selection: $block.sessionMinutes) {
                Text("No limit").tag(Int?.none)
                ForEach(BlockChoices.minuteOptions, id: \.self) { Text("\($0) min").tag(Int?.some($0)) }
            }
            .listRowBackground(Palette.surface1)
            Picker("Length", selection: $block.weeks) {
                ForEach(BlockChoices.weekOptions, id: \.self) { Text("\($0) weeks").tag($0) }
            }
            .listRowBackground(Palette.surface1)
            Picker("Exercises", selection: $block.exercises) {
                Text("Keep my main lifts").tag(BlockChoices.Exercises.keep)
                Text("Fresh start").tag(BlockChoices.Exercises.fresh)
            }
            .listRowBackground(Palette.surface1)
        } header: {
            SectionLabel("Your block")
        } footer: {
            Text(verbatim: Self.footer(block, experience: experience))
        }
        .pickerStyle(.menu)
        .cue(.selection, trigger: block)
    }

    /// Up to two muscles, each a checkmark in one menu.
    private var focusMenu: some View {
        LabeledContent("Bring up") {
            Menu {
                ForEach(BlockChoices.Focus.allCases) { muscle in
                    Toggle(
                        muscle.name,
                        isOn: Binding(get: { block.focus.contains(muscle) }, set: { _ in block.toggle(muscle) })
                    )
                    .disabled(!block.focus.contains(muscle) && block.focus.count >= BlockChoices.maxFocus)
                }
            } label: {
                Text(verbatim: block.focusText ?? String(localized: "Nothing in particular"))
            }
        }
        .listRowBackground(Palette.surface1)
    }

    /// What the choices add up to: the sets each muscle starts at, and the deload.
    static func footer(_ block: BlockChoices, experience: Experience) -> String {
        let start = ProgramAsk(experience: experience, block: block).startingSets
        let deload = String(localized: "Week \(block.weeks) is a deload to clear fatigue.")
        guard let names = block.focusText else {
            return String(
                localized: "Each muscle starts at \(start) hard sets a week and adds sets as its lifts progress. ")
                + deload
        }
        let focused = start + BlockChoices.focusSets
        // A target, not a promise: a muscle trained in one or two slots can land under it.
        let focus = String(
            localized: "\(names): trained first in their workouts, aiming for \(focused) hard sets a week. ")
        return focus + String(localized: "The rest start at \(start). ") + deload
    }
}
