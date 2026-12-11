import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Weekly sets per muscle group as bars, over a grey band for the range most
/// lifters grow on. Numbers are always printed; the bars only support them.
struct VolumeBars: View {
    let rows: [PlanVolume.Row]
    /// Earlier values, to show "12 → 13" in a review.
    var before: [MuscleGroup: Double] = [:]

    var body: some View {
        let top = max(PlanVolume.suggested.upperBound, rows.map(\.sets).max() ?? 0)
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(rows) { row in
                HStack(spacing: Space.s3) {
                    Text(verbatim: name(row.group))
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 84, alignment: .leading)
                    GeometryReader { proxy in
                        let width = proxy.size.width
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.fillControl)
                            Rectangle()
                                .fill(Palette.fillControlStrong)
                                .frame(
                                    width: width * (PlanVolume.suggested.upperBound - PlanVolume.suggested.lowerBound)
                                        / top
                                )
                                .offset(x: width * PlanVolume.suggested.lowerBound / top)
                            Capsule()
                                .fill(Palette.accent)
                                .frame(width: max(6, width * row.sets / top))
                        }
                        .clipShape(.capsule)
                    }
                    .frame(height: 8)
                    Text(verbatim: value(row))
                        .font(.topsetFootnote.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                        .frame(minWidth: 28, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(name(row.group)), \(value(row)) sets a week"))
            }
        }
        .padding(.vertical, Space.s2)
    }

    private func value(_ row: PlanVolume.Row) -> String {
        let now = decimalText(row.sets)
        guard let earlier = before[row.group], earlier != row.sets else { return now }
        return "\(decimalText(earlier)) → \(now)"
    }

    private func name(_ group: MuscleGroup) -> String {
        group.rawValue.prefix(1).uppercased() + group.rawValue.dropFirst()
    }
}
