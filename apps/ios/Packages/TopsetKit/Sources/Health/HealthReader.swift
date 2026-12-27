import Contracts
import Foundation
import HealthKit
import Store

/// Reads one value per metric per day from Apple Health: the day's average
/// HRV and resting heart rate, the latest body weight, waist and body fat, and
/// each night's sleep. A body measure with nothing in the window still brings
/// its newest reading however old, since many people weigh in only now and
/// then. Body readings Topset wrote itself are skipped, since the phone
/// already holds them as the lifter's own entries. A metric the lifter
/// declined to share reads as empty, because HealthKit never says which types
/// were refused.
struct HealthReader {
    let store: HKHealthStore
    let calendar: Calendar

    /// What a read brings back.
    struct Reading {
        var records: [MetricRecord]
        /// When each night's sleep began, by the day the lifter woke up.
        var sleepStarts: [String: Date]
    }

    /// Every metric for the `days` days up to and including `now`'s day.
    func read(days: Int, now: Date = .now) async -> Reading {
        let start = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -(days - 1), to: now) ?? now)
        let span = DateInterval(start: start, end: max(now, start))
        async let hrv = averages(.heartRateVariabilitySDNN, unit: .secondUnit(with: .milli), as: .hrvMs, in: span)
        async let resting = averages(
            .restingHeartRate, unit: .count().unitDivided(by: .minute()), as: .restingHrBpm, in: span)
        async let weight = body(.bodyweightLb, in: span)
        async let waist = body(.waistIn, in: span)
        async let fat = body(.bodyFatPct, in: span)
        async let sleep = sleep(from: start.addingTimeInterval(-12 * 3600), to: now)
        let nights = await sleep
        let records = await hrv + resting + weight + waist + fat + nights.records
        return Reading(records: records, sleepStarts: nights.sleepStarts)
    }

    private func averages(
        _ identifier: HKQuantityTypeIdentifier, unit: HKUnit, as kind: MetricKind, in span: DateInterval
    ) async -> [MetricRecord] {
        let samples = Self.samples(HKQuantityType(identifier), in: span)
        return await daily(samples, options: .discreteAverage, in: span) { statistics in
            statistics.averageQuantity().map { (kind, $0.doubleValue(for: unit), statistics.endDate) }
        }
    }

    /// The window's days of one body measure, or else its newest reading before it.
    private func body(_ kind: MetricKind, in span: DateInterval) async -> [MetricRecord] {
        let days = await latest(kind, in: span)
        guard days.isEmpty else { return days }
        return await newest(kind, before: span.start).map { [$0] } ?? []
    }

    /// The newest reading of one body measure from any app but Topset, before `end`.
    private func newest(_ kind: MetricKind, before end: Date) async -> MetricRecord? {
        guard let (type, unit, factor) = BodyExport.quantity(kind) else { return nil }
        let topset = HKQuery.predicateForObjects(from: HKSource.default())
        let earlier = HKQuery.predicateForSamples(withStart: nil, end: end)
        let query = HKSampleQueryDescriptor(
            predicates: [
                .quantitySample(
                    type: type,
                    predicate: NSCompoundPredicate(andPredicateWithSubpredicates: [
                        earlier, NSCompoundPredicate(notPredicateWithSubpredicate: topset),
                    ]))
            ],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1)
        let found: [HKQuantitySample]
        do {
            found = try await query.result(for: store)
        } catch {
            Diagnostics.report(error, area: "health.body")
            return nil
        }
        guard let sample = found.first else { return nil }
        let value = (sample.quantity.doubleValue(for: unit) / factor * 10).rounded() / 10
        return MetricRecord(
            type: kind, value: value, measuredAt: sample.endDate,
            localDate: LocalDate.string(for: sample.endDate, calendar: calendar))
    }

    /// The day's latest reading from any app but Topset, in Topset's own
    /// unit: pounds, inches, or percent rather than Health's fraction.
    private func latest(_ kind: MetricKind, in span: DateInterval) async -> [MetricRecord] {
        guard let (type, unit, factor) = BodyExport.quantity(kind) else { return [] }
        let samples = Self.samples(type, in: span, skippingTopset: true)
        return await daily(samples, options: .mostRecent, in: span) { statistics in
            guard let quantity = statistics.mostRecentQuantity() else { return nil }
            let measured = statistics.mostRecentQuantityDateInterval()?.end ?? statistics.endDate
            return (kind, (quantity.doubleValue(for: unit) / factor * 10).rounded() / 10, measured)
        }
    }

    /// The samples of one type in the span, leaving out Topset's own when asked.
    private static func samples(
        _ type: HKQuantityType, in span: DateInterval, skippingTopset: Bool = false
    ) -> HKSamplePredicate<HKQuantitySample> {
        var predicates = [HKQuery.predicateForSamples(withStart: span.start, end: span.end)]
        if skippingTopset {
            let topset = HKQuery.predicateForObjects(from: HKSource.default())
            predicates.append(NSCompoundPredicate(notPredicateWithSubpredicate: topset))
        }
        return .quantitySample(type: type, predicate: NSCompoundPredicate(andPredicateWithSubpredicates: predicates))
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

    /// One statistics bucket per calendar day, each turned into a record.
    private func daily(
        _ samples: HKSamplePredicate<HKQuantitySample>,
        options: HKStatisticsOptions,
        in span: DateInterval,
        value: (HKStatistics) -> (MetricKind, Double, Date)?
    ) async -> [MetricRecord] {
        await buckets(samples, options: options, in: span).compactMap { statistics in
            guard let (kind, number, measured) = value(statistics) else { return nil }
            let day = LocalDate.string(for: statistics.startDate, calendar: calendar)
            return MetricRecord(type: kind, value: number, measuredAt: measured, localDate: day)
        }
    }

    /// Health's own sums or averages, one for each calendar day of the span.
    private func buckets(
        _ samples: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions, in span: DateInterval
    ) async -> [HKStatistics] {
        let query = HKStatisticsCollectionQueryDescriptor(
            predicate: samples, options: options, anchorDate: span.start, intervalComponents: DateComponents(day: 1))
        do {
            return try await query.result(for: store).statistics()
        } catch {
            Diagnostics.report(error, area: "health.daily")
            return []
        }
    }

    private func sleep(from start: Date, to end: Date) async -> Reading {
        let query = HKSampleQueryDescriptor(
            predicates: [
                .categorySample(
                    type: HKCategoryType(.sleepAnalysis),
                    predicate: HKQuery.predicateForSamples(withStart: start, end: end))
            ],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples: [HKCategorySample]
        do {
            samples = try await query.result(for: store)
        } catch {
            Diagnostics.report(error, area: "health.sleep")
            return Reading(records: [], sleepStarts: [:])
        }
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        let intervals = samples.filter { asleep.contains($0.value) }.map {
            DateInterval(start: $0.startDate, end: $0.endDate)
        }
        let wakeTimes = Dictionary(grouping: intervals) { SleepNights.wakeDay(of: $0, calendar: calendar) }
        let records = SleepNights.minutes(asleep: intervals, calendar: calendar).map { day, minutes in
            let woke = wakeTimes[day]?.map(\.end).max() ?? end
            return MetricRecord(type: .sleepMin, value: minutes, measuredAt: woke, localDate: day)
        }
        return Reading(records: records, sleepStarts: SleepNights.starts(asleep: intervals, calendar: calendar))
    }
}
