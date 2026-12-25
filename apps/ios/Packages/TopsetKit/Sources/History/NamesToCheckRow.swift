import DesignSystem
import SwiftUI

/// The one thing left after an import: the names Topset wasn't sure of, at
/// the top of History until the lifter has looked.
struct NamesToCheckRow: View {
    let count: Int

    var body: some View {
        NavigationLink(value: ImportedNamesScreen.Route()) {
            HStack(spacing: Space.s3) {
                StepNumber(count)
                VStack(alignment: .leading, spacing: 2) {
                    Text(count == 1 ? "Name to check" : "Names to check")
                        .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("Best guesses are in").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("^[\(count) name](inflect: true) to check. Best guesses are in."))
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    NavigationStack {
        NamesToCheckRow(count: 2).padding().background(Palette.bg)
    }
}
