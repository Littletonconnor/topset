@_exported import Foundation
@_exported import FoundationGaps

public protocol AXDataAxisDescriptor: AnyObject {}
public final class AXNumericDataAxisDescriptor: NSObject, AXDataAxisDescriptor {
    public let title: String
    public let range: ClosedRange<Double>
    public let valueDescriptionProvider: (Double) -> String
    public init(
        title: String, range: ClosedRange<Double>, gridlinePositions: [Double],
        valueDescriptionProvider: @escaping (Double) -> String
    ) {
        self.title = title
        self.range = range
        self.valueDescriptionProvider = valueDescriptionProvider
    }
}
public final class AXDataPoint: NSObject {
    public let xValue: Double
    public let yValue: Double?
    public init(x: Double, y: Double?, additionalValues: [Double] = [], label: String? = nil) {
        (xValue, yValue) = (x, y)
    }
}
public final class AXDataSeriesDescriptor: NSObject {
    public let name: String?
    public let isContinuous: Bool
    public let dataPoints: [AXDataPoint]
    public init(name: String, isContinuous: Bool, dataPoints: [AXDataPoint]) {
        (self.name, self.isContinuous, self.dataPoints) = (name, isContinuous, dataPoints)
    }
}
public final class AXChartDescriptor: NSObject {
    public let title: String?
    public let summary: String?
    public let xAxis: any AXDataAxisDescriptor
    public let yAxis: AXNumericDataAxisDescriptor?
    public let series: [AXDataSeriesDescriptor]
    public init(
        title: String?, summary: String?, xAxis: any AXDataAxisDescriptor, yAxis: AXNumericDataAxisDescriptor?,
        additionalAxes: [any AXDataAxisDescriptor] = [], series: [AXDataSeriesDescriptor]
    ) {
        (self.title, self.summary, self.xAxis, self.yAxis, self.series) = (title, summary, xAxis, yAxis, series)
    }
}
@MainActor public protocol AXChartDescriptorRepresentable { func makeChartDescriptor() -> AXChartDescriptor }
public enum AccessibilityNotification {
    public struct Announcement {
        public init(_ message: String) {}
        public init(_ message: AttributedString) {}
        public func post() {}
    }
}
