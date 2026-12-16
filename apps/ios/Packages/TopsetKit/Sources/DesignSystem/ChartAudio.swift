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
    /// Read after each value, such as "lb" or "sets"; empty for none.
    let unit: String

    /// - Parameters:
    ///   - title: What the chart shows, such as "Estimated max".
    ///   - measure: The y axis's name, such as "Weight".
    ///   - unit: Read after each value, such as "lb".
    public init(title: String, measure: String, unit: String, points: [Point], continuous: Bool = true) {
        self.title = title
        self.measure = measure
        self.unit = unit
        self.points = points
        self.continuous = continuous
    }

    public func makeChartDescriptor() -> AXChartDescriptor {
        let times = points.map(\.date.timeIntervalSinceReferenceDate)
        let values = points.map(\.value)
        let xAxis = AXNumericDataAxisDescriptor(
            title: String(localized: "Date"), range: Self.span(times), gridlinePositions: []
        ) { time in
            Date(timeIntervalSinceReferenceDate: time).formatted(date: .abbreviated, time: .omitted)
        }
        let unit = unit
        let yAxis = AXNumericDataAxisDescriptor(
            title: measure, range: Self.span(values), gridlinePositions: []
        ) { value in
            Self.spoken(value, unit: unit)
        }
        let series = AXDataSeriesDescriptor(
            name: title, isContinuous: continuous,
            dataPoints: points.map { AXDataPoint(x: $0.date.timeIntervalSinceReferenceDate, y: $0.value) })
        return AXChartDescriptor(
            title: title, summary: nil, xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: [series])
    }

    /// "185 lb", "12.5 sets": one decimal at most.
    static func spoken(_ value: Double, unit: String) -> String {
        let number = value.formatted(.number.precision(.fractionLength(0...1)))
        return unit.isEmpty ? number : "\(number) \(unit)"
    }

    /// The lowest to the highest value, never empty: one point still plays.
    static func span(_ values: [Double]) -> ClosedRange<Double> {
        let low = values.min() ?? 0
        return low...max(values.max() ?? low, low + 1)
    }
}
