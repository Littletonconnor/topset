import DesignSystem
import SwiftUI

/// Frequency: "21 of the last 26 weeks", what a usual week holds, one bar a
/// week as tall as its hard sets, and when last. Nothing taps, so nothing
/// is blue.
struct FrequencyCard: View {
    let weeks: LiftWeeks

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: "\(weeks.trained)").numberStyle(.md).foregroundStyle(Palette.ink)
                    Text(verbatim: weeks.ofWeeks).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                }
                Text(verbatim: weeks.detail).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, Space.s4).padding(.top, Space.s4)
            bars
                .padding(.horizontal, Space.s4).padding(.top, Space.s3).padding(.bottom, Space.s3)
                .accessibilityHidden(true)
            if let last = weeks.last, let ago = weeks.ago {
                Divider().overlay(Palette.separator)
                HStack(alignment: .firstTextBaseline) {
                    Text("Last time \(Text(verbatim: last).fontWeight(.semibold).foregroundStyle(Palette.ink))")
                    Spacer(minLength: Space.s2)
                    Text(verbatim: ago)
                }
                .font(.topsetBody).foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s4).frame(minHeight: HitTarget.min)
            }
        }
        .cardSurface()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: weeks.spoken))
    }

    private var bars: some View {
        HStack(alignment: .top, spacing: 3) {
            ForEach(weeks.bars) { bar in
                VStack(alignment: .leading, spacing: Space.s1) {
                    ZStack(alignment: .bottom) {
                        Color.clear
                        switch bar.kind {
                        case .off:
                            Circle().fill(Palette.ink3.opacity(0.5)).frame(width: 4, height: 4)
                        case .light, .hard:
                            RoundedRectangle(cornerRadius: 3)
                                .fill(bar.kind == .hard ? Palette.statusUp : Palette.ink3)
                                .frame(height: 64 * bar.height)
                        }
                    }
                    .frame(maxWidth: 22).frame(height: 64)
                    Text(verbatim: bar.month ?? " ").font(.caption2).foregroundStyle(Palette.ink3)
                        .fixedSize().frame(width: 1, alignment: .leading)
                }
            }
        }
    }
}
