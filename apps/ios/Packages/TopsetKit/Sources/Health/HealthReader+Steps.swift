import Foundation
import HealthKit
import Store

/// Steps by day, and when they begin.
extension HealthReader {
    /// When Health's oldest step was taken; nil with none, or none shared.
    func firstStep() async -> Date? {
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.stepCount))],
            sortDescriptors: [SortDescriptor(\.startDate)], limit: 1)
        do {
            return try await query.result(for: store).first?.startDate
        } catch {
            Diagnostics.report(error, area: "health.steps")
            return nil
        }
    }

    /// Steps by local day. Summed by Health, which counts a phone and a watch
    /// carried together once.
    func steps(from start: Date, now: Date) async -> [String: Int] {
        let span = DateInterval(start: calendar.startOfDay(for: start), end: max(now, start))
        let days = await buckets(
            Self.samples(HKQuantityType(.stepCount), in: span), options: .cumulativeSum, in: span)
        let counted = days.compactMap { day in
            day.sumQuantity().map {
                (LocalDate.string(for: day.startDate, calendar: calendar), Int($0.doubleValue(for: .count()).rounded()))
            }
        }
        return Dictionary(counted.filter { $0.1 > 0 }) { _, new in new }
    }
}
