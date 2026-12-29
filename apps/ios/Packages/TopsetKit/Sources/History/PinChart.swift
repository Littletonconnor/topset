import Charts
import DesignSystem
import Store
import SwiftUI

/// A lift's pins on its sky. Touch and hold one to read it; the words above show it.
struct PinChart: View {
    let picture: SkyPicture
    let light: TrailLight
    let width: CGFloat
    /// The pin under the finger, or the one the page was opened for.
    @Binding var selected: LiftPins.Pin.ID?

    @State private var touched: Double?

    var body: some View {
        LoadPins(picture.drawn, light: light, touched: selected)
            .overlay(alignment: .topLeading) {
                touches
                    .frame(width: LoadPins.reach(picture.drawn.count, width: width))
                    .padding(.leading, LoadPins.leading)
            }
            .onChange(of: touched) { _, place in
                selected = place.map { min(max(Int($0.rounded()), 0), picture.drawn.count - 1) }
            }
            .cue(.selection, trigger: selected)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Each workout"))
            .accessibilityChartDescriptor(DotAudio(lift: picture.lift))
    }

    /// Nothing to see: the system's own touch and hold, which leaves the page free to scroll.
    private var touches: some View {
        Chart(picture.pins.pins) { pin in
            PointMark(x: .value("Workout", Double(pin.id)), y: .value(picture.lift.measure.title, 0.0))
                .foregroundStyle(.clear)
        }
        .chartXScale(domain: -0.5...(Double(picture.drawn.count) - 0.5), range: .plotDimension(padding: 0))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXSelection(value: $touched)
    }
}
