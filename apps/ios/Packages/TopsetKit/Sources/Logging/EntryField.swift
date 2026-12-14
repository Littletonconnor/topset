import DesignSystem
import SwiftUI

/// One number on the set keypad: a small caps label with the target range
/// on its right, over the value. Ringed in blue, with a caret, while the
/// keypad types into it.
struct EntryField: View {
    let title: LocalizedStringKey
    let text: String
    let unit: String?
    /// "4–6": the plan's range for this number.
    let range: String?
    let focused: Bool
    let onFocus: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var caret: CGFloat = 30

    var body: some View {
        Button(action: onFocus) {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack {
                    Text(title).layoutPriority(1)
                    Spacer(minLength: Space.s1)
                    if let range { Text(verbatim: range).monospacedDigit() }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .font(.topsetMicro).textCase(.uppercase).tracking(0.6)
                .foregroundStyle(focused ? Palette.accentText : Palette.ink2)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(verbatim: text.isEmpty ? "–" : text)
                        .numberStyle(.lg)
                        .fontWeight(.semibold)
                        .foregroundStyle(text.isEmpty ? Palette.ink2 : Palette.ink)
                        .contentTransition(.numericText())
                    if let unit, !text.isEmpty {
                        Text(verbatim: unit).font(.topsetCallout).foregroundStyle(Palette.ink2)
                    }
                    if focused {
                        let height = caret
                        Capsule().fill(Palette.accentText).frame(width: 2.5, height: height)
                            .alignmentGuide(.firstTextBaseline) { $0[.bottom] - height * 0.12 }
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s3)
            .padding(.vertical, Space.s2 + 2)
            .background(focused ? Palette.surface1 : Palette.fillControl, in: .rect(cornerRadius: Radius.md + 2))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.md + 2)
                    .strokeBorder(focused ? Palette.accentText : .clear, lineWidth: 2.5)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: text.isEmpty ? "empty" : text + (unit.map { " \($0)" } ?? "")))
        .accessibilityAddTraits(focused ? .isSelected : [])
    }
}
