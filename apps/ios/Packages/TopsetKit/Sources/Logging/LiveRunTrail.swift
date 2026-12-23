import DesignSystem
import SwiftUI
import Training

/// The second page, for a lifter with friends: the week's trail with their
/// face moving up it, over one panel with distance, time and the cheers waiting.
struct LiveRunTrail: View {
    let reading: LiveRunReading
    let cheers: AnyView?
    let trail: (CGFloat) -> AnyView

    @State private var covered: CGFloat = 180

    var body: some View {
        trail(covered)
            .overlay(alignment: .bottom) {
                panel
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s8 + Space.s4)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        covered = $0
                    }
            }
    }

    private var panel: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(alignment: .firstTextBaseline) {
                    figure(reading.distanceText, label: Text(verbatim: reading.unitText), side: .leading)
                    Spacer(minLength: Space.s4)
                    figure(timeText(reading.seconds), label: Text("Time"), side: .trailing)
                }
                cheers
            }
        }
    }

    private func figure(_ value: String, label: Text, side: HorizontalAlignment) -> some View {
        VStack(alignment: side, spacing: 0) {
            Text(verbatim: value).numberStyle(.lg).foregroundStyle(reading.paused ? Palette.ink2 : Palette.ink)
            label.font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }
}
