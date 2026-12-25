import DesignSystem
import Store
import SwiftUI
import Training

/// Focus and length: muscles to bring up and how long the block runs, for a
/// lifter who wants more say than the two questions give. No AI needed.
struct ReadyAdjustScreen: View {
    @Binding var block: BlockChoices
    let choices: [BlockChoices.Focus]
    var program: ReadyPrograms.Program?

    var body: some View {
        List {
            SceneSection(
                SceneCard(
                    block.focus.first?.group.liftID ?? block.goal.liftID,
                    title: Text(verbatim: block.focusText ?? String(localized: "Everything together")),
                    detail: Text("\(block.weeks) weeks, the last one easy")))
            Section {
                FocusMenu(block: $block, choices: choices)
            } footer: {
                Text("Up to two, trained early with more sets. A change here puts back lifts you swapped.")
            }
            Section {
                Picker("Length", selection: $block.weeks) {
                    ForEach(program.map(ReadyProgram.weekOptions) ?? BlockChoices.weekOptions, id: \.self) {
                        Text("\($0) weeks").tag($0)
                    }
                }
                .listRowBackground(Palette.surface1)
            } footer: {
                let lighter = program.map { ReadyProgram.lighterWeeks(block.weeks, of: $0) } ?? [block.weeks]
                if lighter.count > 1 {
                    Text("Weeks \(lighter.map(String.init).formatted(.list(type: .and))) are deloads to clear fatigue.")
                } else {
                    Text("Week \(block.weeks) is a deload to clear fatigue.")
                }
            }
        }
        .pickerStyle(.menu)
        .cue(.selection, trigger: block)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Focus and length")
        .navigationBarTitleDisplayMode(.inline)
    }
}
