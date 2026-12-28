import DesignSystem
import SwiftUI
import Training

/// A row of keys for how hard a set was, 6 to 10, or the reps left in a first
/// year, each with what it means. The plan's target wears a blue ring and the
/// picked key is blue, as on the workout's keypad.
struct RatingKeys: View {
    let picked: Double?
    let target: Bounds?
    let onPick: (Double) -> Void

    @Environment(\.effortScale) private var effort
    @Environment(\.dynamicTypeSize) private var typeSize

    static let height: CGFloat = 86

    var body: some View {
        let row =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
        row {
            ForEach([6.0, 7, 8, 9, 10], id: \.self) { key($0) }
        }
    }

    private func key(_ value: Double) -> some View {
        let on = picked == value
        let aim = !on && SetKeypad.isTarget(value, target)
        return Button {
            onPick(value)
        } label: {
            VStack(spacing: 2) {
                Text(verbatim: effort.value(value)).font(.topsetTitle1).monospacedDigit()
                Text(verbatim: Self.meaning(value, effort)).font(.topsetFootnote)
                    .foregroundStyle(on ? Palette.onAccent : Palette.ink2)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(on ? Palette.onAccent : Palette.ink)
            .frame(maxWidth: .infinity, minHeight: Self.height)
            .background(on ? Palette.accent : Palette.surface1, in: .rect(cornerRadius: Radius.md))
            .overlay {
                if aim { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.accentText, lineWidth: 1.5) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .motion(.tap, value: on)
        .accessibilityLabel(Text(verbatim: spoken(value) + (aim ? String(localized: ", target") : "")))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Under a key: "2 left" beside an RPE, "left" beside a count of reps.
    static func meaning(_ value: Double, _ effort: EffortScale) -> String {
        effort == .repsLeft && value < 10 ? String(localized: "left") : effort.keyLabel(value)
    }

    /// "RPE 8, 2 left", or "2 reps left".
    private func spoken(_ value: Double) -> String {
        effort == .rpe
            ? "\(effort.rated(value)), \(effort.keyLabel(value))" : "\(effort.value(value)) \(effort.keyLabel(value))"
    }
}
