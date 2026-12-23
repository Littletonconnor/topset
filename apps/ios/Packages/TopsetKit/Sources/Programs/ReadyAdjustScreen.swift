import DesignSystem
import Store
import SwiftUI

/// Focus and length: muscles to bring up and how long the block runs, for a
/// lifter who wants more say than the two questions give. No AI needed.
struct ReadyAdjustScreen: View {
    @Binding var block: BlockChoices

    var body: some View {
        List {
            Section {
                FocusMenu(block: $block)
            } footer: {
                Text("Up to two, trained early with more hard sets. A change here puts back lifts you swapped.")
            }
            Section {
                Picker("Length", selection: $block.weeks) {
                    ForEach(BlockChoices.weekOptions, id: \.self) { Text("\($0) weeks").tag($0) }
                }
                .listRowBackground(Palette.surface1)
            } footer: {
                Text("Week \(block.weeks) is a deload to clear fatigue.")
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
