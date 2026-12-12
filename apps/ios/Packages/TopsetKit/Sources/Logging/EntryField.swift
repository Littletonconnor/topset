import DesignSystem
import SwiftUI

/// One of the two numbers on the set sheet: a label over a big rounded value,
/// ringed in volt while the keypad types into it.
struct EntryField: View {
    let title: LocalizedStringKey
    let text: String
    let unit: String?
    let focused: Bool
    let onFocus: () -> Void

    var body: some View {
        Button(action: onFocus) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: text.isEmpty ? "–" : text)
                        .numberStyle(.xl)
                        .fontDesign(.rounded)
                        .monospacedDigit()
                        .foregroundStyle(text.isEmpty ? Palette.ink3 : Palette.ink)
                        .contentTransition(.numericText())
                    if let unit {
                        Text(verbatim: unit).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.lg)
                    .strokeBorder(focused ? Palette.accentText : .clear, lineWidth: 2.5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: text.isEmpty ? "empty" : text + (unit.map { " \($0)" } ?? "")))
        .accessibilityAddTraits(focused ? .isSelected : [])
    }
}
