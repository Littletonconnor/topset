import DesignSystem
import Store
import SwiftUI
import Training

/// The set that would give the lifter their level, with a key for each answer
/// to how hard it was: RPE, or reps left for someone in their first year.
struct StrengthRatingKeys: View {
    let set: OwnStrength.Unrated
    let onPick: (Double) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let effort = EffortScale.current
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
        VStack(alignment: .leading, spacing: Space.s3) {
            SideBySide(alignment: .firstTextBaseline) {
                Text(verbatim: WorkSet(loadLb: set.loadLb, reps: set.reps).display)
                    .numberStyle(.md)
                    .foregroundStyle(Palette.ink)
            } trailing: {
                Text(verbatim: effort.title).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            layout {
                ForEach([7.0, 8, 9, 10], id: \.self) { value in
                    Button {
                        onPick(value)
                    } label: {
                        VStack(spacing: 0) {
                            Text(verbatim: effort.value(value)).font(.topsetTitle2).monospacedDigit()
                            Text(verbatim: effort.keyLabel(value)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                        .foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.primary)
                        .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: "\(effort.rated(value)), \(effort.keyLabel(value))"))
                }
            }
        }
    }
}
