import DesignSystem
import Store
import SwiftUI

/// Bring up: up to two muscles, each a checkmark in one menu.
struct FocusMenu: View {
    @Binding var block: BlockChoices

    var body: some View {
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
}
