import DesignSystem
import Store
import SwiftUI

/// Bring up: up to two muscles, each a checkmark in one menu.
struct FocusMenu: View {
    @Binding var block: BlockChoices
    /// The muscles on offer: all of them, or the ones a home program has a lift for.
    var choices = BlockChoices.Focus.allCases

    var body: some View {
        LabeledContent("Bring up") {
            Menu {
                ForEach(choices) { muscle in
                    Toggle(
                        muscle.name,
                        isOn: Binding(get: { block.focus.contains(muscle) }, set: { _ in block.toggle(muscle) })
                    )
                    .disabled(!block.focus.contains(muscle) && block.focus.count >= BlockChoices.maxFocus)
                }
            } label: {
                HStack(spacing: Space.s1) {
                    Text(verbatim: block.focusText ?? String(localized: "Nothing in particular"))
                    Image(systemName: "chevron.up.chevron.down").font(.topsetFootnote).accessibilityHidden(true)
                }
            }
        }
        .listRowBackground(Palette.surface1)
    }
}
