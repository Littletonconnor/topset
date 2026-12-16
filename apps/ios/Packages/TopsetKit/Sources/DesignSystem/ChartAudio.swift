import Accessibility
import Foundation
import SwiftUI

/// A chart's Audio Graph: with VoiceOver on, the lifter can play the chart as
/// rising and falling tones and step through each point, the way Health's
/// charts read. Give it the same points the chart draws.
public struct ChartAudio: AXChartDescriptorRepresentable {
    public struct Point: Sendable {
        public let date: Date
        public let value: Double

        public init(date: Date, value: Double) {
            self.date = date
            self.value = value
        }
    }

    let title: String
    let measure: String
    let points: [Point]
    /// True for a line, false for bars.
    let continuous: Bool
    /// How VoiceOver reads a value: the same words the screen shows for it.
    let spoken: @Sendable (Double) -> String

    /// A chart of counts, read with one decimal at most and `unit` after.
    /// - Parameters:
    ///   - title: What the chart shows, such as "Hard sets".
    ///   - measure: The y axis's name, such as "Sets".
    ///   - unit: Read after each value, such as "sets".
    public init(title: String, measure: String, unit: String, points: [Point], continuous: Bool = true) {
        self.init(title: title, measure: measure, points: points, continuous: continuous) {
            Self.spoken($0, unit: unit)
        }
    }

    /// A chart whose values the caller words, such as loads through the load formatter.
    public init(
        title: String, measure: String, points: [Point], continuous: Bool = true,
        spoken: @escaping @Sendable (Double) -> String
    ) {
        self.title = title
        self.measure = measure
        self.points = points
        self.continuous = continuous
        self.spoken = spoken
    }

    public func makeChartDescriptor() -> AXChartDescriptor {
        let times = points.map(\.date.timeIntervalSinceReferenceDate)
        let values = points.map(\.value)
        let xAxis = AXNumericDataAxisDescriptor(
            title: String(localized: "Date"), range: Self.span(times), gridlinePositions: []
        ) { time in
            Date(timeIntervalSinceReferenceDate: time).formatted(date: .abbreviated, time: .omitted)
        }
        let yAxis = AXNumericDataAxisDescriptor(
            title: measure, range: Self.span(values), gridlinePositions: [], valueDescriptionProvider: spoken)
        let series = AXDataSeriesDescriptor(
            name: title, isContinuous: continuous,
            dataPoints: points.map { AXDataPoint(x: $0.date.timeIntervalSinceReferenceDate, y: $0.value) })
        return AXChartDescriptor(
            title: title, summary: nil, xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: [series])
    }

    /// "12.5 sets": one decimal at most.
    public nonisolated static func spoken(_ value: Double, unit: String) -> String {
        let number = value.formatted(.number.precision(.fractionLength(0...1)))
        return unit.isEmpty ? number : "\(number) \(unit)"
    }

    /// The lowest to the highest value, never empty: one point still plays.
    nonisolated static func span(_ values: [Double]) -> ClosedRange<Double> {
        let low = values.min() ?? 0
        return low...max(values.max() ?? low, low + 1)
    }
}
