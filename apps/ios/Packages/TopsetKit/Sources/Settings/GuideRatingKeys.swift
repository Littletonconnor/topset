import DesignSystem
import SwiftUI
import Training

/// The rating keys with the plan's effort ringed: RPE 6 to 10, or the reps left.
struct GuideRatingKeys: View {
    let repsLeft: Bool

    var body: some View {
        HStack(spacing: Space.s2) {
            ForEach([6.0, 7, 8, 9, 10], id: \.self) { rpe in
                VStack(spacing: 2) {
                    Text(verbatim: key(rpe)).numberStyle(.md).foregroundStyle(Palette.ink)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    if !repsLeft {
                        Text(verbatim: RPE.reserveLabel(rpe)).font(.topsetMicro).foregroundStyle(Palette.ink2)
                            .lineLimit(1).minimumScaleFactor(0.5)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.md))
                .overlay {
                    if rpe == 8 {
                        RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.accentText, lineWidth: 2)
                    }
                }
            }
        }
    }

    private func key(_ rpe: Double) -> String {
        guard repsLeft else { return decimalText(rpe) }
        return rpe <= 6 ? "4+" : decimalText(RPE.repsInReserve(rpe))
    }
}
