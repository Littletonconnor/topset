import DesignSystem
import SwiftUI

/// The words on the ground under a lift's pins: the dates, each under its own, and how often the lift is done. One
/// height in every range, so the switch under it never moves.
struct SkyGround: View {
    /// Nil with nothing to say yet; the lines keep their height.
    let picture: SkyPicture?
    let width: CGFloat
    let light: TrailLight
    let selected: LiftPins.Pin.ID?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if !typeSize.isAccessibilitySize {
                LoadPins.Names(picture?.drawn ?? [], light: light, width: width, touched: selected)
            }
            SideBySide(alignment: .firstTextBaseline) {
                often.font(.topsetCallout.weight(.semibold)).foregroundStyle(.white)
            } trailing: {
                if let caption = picture?.caption {
                    Text(verbatim: caption).font(.topsetFootnote).foregroundStyle(light.groundInk)
                }
            }
            .padding(.horizontal, Space.s5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "48 of 51 weeks", or how many workouts there are while there are too few weeks to count.
    private var often: Text {
        guard let lift = picture?.lift, !lift.dots.isEmpty else { return Text(verbatim: " ") }
        return Text(verbatim: "\(lift.frequency.value) \(lift.frequency.unit)")
    }
}
