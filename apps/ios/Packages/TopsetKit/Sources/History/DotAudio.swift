import DesignSystem
import Store
import SwiftUI

/// A lift's dots as VoiceOver's Audio Graph plays them, built only when it asks.
struct DotAudio: AXChartDescriptorRepresentable {
    let lift: LiftDots

    func makeChartDescriptor() -> AXChartDescriptor {
        ChartAudio(
            title: String(localized: "Each workout"), measure: lift.measure.title,
            points: lift.dots.map { ChartAudio.Point(date: $0.date, value: $0.value) }, continuous: false
        ) { [measure = lift.measure] value in measure.text(value) }
        .makeChartDescriptor()
    }
}
