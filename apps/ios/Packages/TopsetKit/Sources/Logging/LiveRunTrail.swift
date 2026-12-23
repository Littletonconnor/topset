import DesignSystem
import SwiftUI
import Training

/// The second page, for a lifter with friends: one panel with distance and
/// time. The week's trail, with their face moving up it, is the whole screen behind it.
struct LiveRunTrail: View {
    let reading: LiveRunReading
    /// Where the panel starts on the screen, so the trail stays clear of it.
    @Binding var top: CGFloat

    var body: some View {
        panel
            .onGeometryChange(for: CGFloat.self) {
                $0.frame(in: .global).minY
            } action: {
                top = $0
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s3)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private var panel: some View {
        Card {
            HStack(alignment: .firstTextBaseline) {
                figure(reading.distanceText, label: Text(verbatim: reading.unitText), side: .leading)
                Spacer(minLength: Space.s4)
                figure(timeText(reading.seconds), label: Text("Time"), side: .trailing)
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
