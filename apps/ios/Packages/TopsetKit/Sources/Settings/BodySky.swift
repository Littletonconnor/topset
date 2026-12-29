import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// The top of Body, or of one measurement's page, in words and a picture: the number, which way it is going, and the
/// scale or the tape it was read from.
struct BodySky: Equatable {
    let eyebrow: String
    /// "182.4", or what to do first.
    let title: String
    let unit: String?
    let detail: String?
    let kit: OwnKit
    /// The two facts on the ground.
    let ground: [String]

    /// Before the first weigh-in.
    static let first = BodySky(
        eyebrow: String(localized: "Your weight"), title: String(localized: "Step on the scale"), unit: nil,
        detail: String(localized: "A few mornings a week is enough"), kit: .scale(nil), ground: [])

    /// The 7-day average, so one heavy morning doesn't swing it, against 4 weeks ago or the lifter's goal.
    static func weight(
        _ trend: BodyTrend, last: Date, goal read: WeightTrailRead? = nil, now: Date = .now
    ) -> BodySky {
        let unit = WeightUnit.current
        let current = read?.weeks.last?.averageLb ?? trend.average7d
        let from = read?.goal.startLb ?? trend.change4w.map { trend.average7d - $0 }
        return BodySky(
            eyebrow: String(localized: "Your weight"), title: BodyText.number(.bodyweightLb, current),
            unit: unit.symbol,
            detail: read.map(WeightGoalText.pace) ?? trend.change4w.map { BodyText.change(.bodyweightLb, $0) },
            kit: .scale(
                .init(
                    now: unit.fromPounds(current), from: from.map(unit.fromPounds),
                    goal: read.map { unit.fromPounds($0.flagLb) })),
            ground: [
                String(localized: "7-day average"),
                read.map(WeightGoalText.goal) ?? when(last, of: .bodyweightLb, now: now),
            ])
    }

    /// One measurement's latest, on the tape it was read from. A scale reads weight and body fat.
    /// - Parameter days: one value a day, newest first.
    static func measurement(_ kind: MetricKind, trend: BodyTrend, days: [BodyQuery.Day], now: Date = .now) -> BodySky {
        let isWeight = kind == .bodyweightLb
        let current = isWeight ? trend.average7d : trend.latest.value
        let reading = BodyText.shown(kind, current)
        let from = trend.change4w.map { BodyText.shown(kind, current - $0) }
        let last = days.first?.measuredAt ?? now
        return BodySky(
            eyebrow: isWeight ? String(localized: "7-day average") : BodyText.title(kind),
            title: BodyText.number(kind, current), unit: BodyText.symbol(kind),
            detail: trend.change4w.map { BodyText.change(kind, $0) },
            kit: MetricKind.lengths.contains(kind)
                ? .tape(.init(now: reading, from: from, isMetric: WeightUnit.current == .kilograms))
                : .scale(.init(now: reading, from: from)),
            ground: [when(last, of: kind, now: now), times(days, now: now)].filter { !$0.isEmpty })
    }

    /// "Weighed in today", "Logged Dec 6".
    static func when(_ date: Date, of kind: MetricKind, now: Date) -> String {
        let isToday = Calendar.current.isDate(date, inSameDayAs: now)
        let day = date.formatted(.dateTime.month(.abbreviated).day())
        if kind == .bodyweightLb {
            return isToday ? String(localized: "Weighed in today") : String(localized: "Weighed in \(day)")
        }
        return isToday ? String(localized: "Logged today") : String(localized: "Logged \(day)")
    }

    /// "14 times since September", with the year once it isn't this one; empty for a first one.
    private static func times(_ days: [BodyQuery.Day], now: Date) -> String {
        guard days.count > 1, let first = days.last?.measuredAt else { return "" }
        let isThisYear = Calendar.current.isDate(first, equalTo: now, toGranularity: .year)
        let month = first.formatted(isThisYear ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
        return String(localized: "\(days.count) times since \(month)")
    }
}
