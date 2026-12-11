import Contracts
import Foundation
import SwiftData
import Training

/// Reads of the Health days the phone holds.
public enum MetricQuery {
    static let readinessKinds = [MetricKind.hrvMs, .restingHrBpm, .sleepMin].map(\.rawValue)

    /// HRV, resting heart rate and sleep for readiness on `date`: the 30 days
    /// before it and the day itself.
    public static func readinessDays(endingOn date: Date, calendar: Calendar = .current) -> FetchDescriptor<BodyMetric>
    {
        let today = LocalDate.string(for: date, calendar: calendar)
        let from = LocalDay.adding(-Readiness.baselineWindowDays, to: today)
        let kinds = readinessKinds
        return FetchDescriptor(
            predicate: #Predicate { $0.localDate >= from && $0.localDate <= today && kinds.contains($0.kindRaw) })
    }

    /// Readiness-v1 for `date` from those days; nil when there are none, so
    /// Home shows nothing to a lifter without Health data.
    public static func readiness(from days: [BodyMetric], on date: Date, calendar: Calendar = .current)
        -> ReadinessResult?
    {
        guard !days.isEmpty else { return nil }
        let inputs = days.map { MetricInput(type: $0.kindRaw, value: $0.value, localDate: $0.localDate) }
        return Readiness.score(inputs, on: LocalDate.string(for: date, calendar: calendar))
    }

    /// Days the server has not taken yet, oldest first.
    static func unsent() -> FetchDescriptor<BodyMetric> {
        FetchDescriptor(predicate: #Predicate { $0.sentAt == nil }, sortBy: [SortDescriptor(\.localDate)])
    }
}
