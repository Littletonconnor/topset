import Foundation
import SwiftData
import Training

/// How far or how long each kind of cardio went the last time, for the tiles
/// that start one: "4 mi, Monday".
public struct CardioLastTimes: Equatable, Sendable {
    /// By the exercise each kind is logged as.
    private let words: [String: String]

    public init() { words = [:] }

    /// - Parameter runs: every piece of cardio, newest first.
    init(_ runs: [RunSummary], unit: WeightUnit = .current, now: Date = .now) {
        words = Dictionary(grouping: runs, by: \.exerciseID)
            .compactMapValues { $0.first.map { Self.text($0, unit: unit, now: now) } }
    }

    /// Off the main actor, so the tiles draw at once and their second line fills in.
    @concurrent
    public static func load(from container: ModelContainer) async -> CardioLastTimes {
        CardioLastTimes(await RunQuery.loadCardio(from: container))
    }

    /// Nil before the first of its kind.
    public func text(for kind: CardioActivity) -> String? { words[kind.exerciseID] }

    private static func text(_ run: RunSummary, unit: WeightUnit, now: Date) -> String {
        let amount = run.metres > 0 ? run.scale.text(run.metres, unit: unit) : lengthText(run.seconds ?? 0)
        switch LocalDay.daysBetween(run.localDate, LocalDate.string(for: now)) {
        case ...0: return String(localized: "\(amount) today")
        case 1: return String(localized: "\(amount) yesterday")
        case 2...6: return "\(amount), \(run.startedAt.formatted(.dateTime.weekday(.wide)))"
        default:
            let isThisYear = Calendar.current.isDate(run.startedAt, equalTo: now, toGranularity: .year)
            let day = Date.FormatStyle.dateTime.month(.abbreviated).day()
            return "\(amount), \(run.startedAt.formatted(isThisYear ? day : day.year()))"
        }
    }
}
