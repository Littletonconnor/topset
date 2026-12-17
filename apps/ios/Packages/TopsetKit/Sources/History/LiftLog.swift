import Foundation
import Store
import Training

/// What a lift's Recent tab draws, worked out once from its history: last
/// time set by set against the session before, and every session as a row
/// whose dot sits at its estimated max on one shared scale, so the list reads
/// as the trend. Plain values, so one session to years is tested without a
/// screen.
nonisolated struct LiftLog: Hashable, Sendable {
    /// One working set of a session, and whether it beat the same set the time before.
    nonisolated struct SetRow: Hashable, Sendable, Identifiable {
        enum State: Hashable, Sendable {
            /// Logged. `beat`: more weight, or more reps at the same weight, than the set before.
            case done(beat: Bool)
            /// Not logged yet, and the one to do now: last time's numbers.
            case next
            /// Not logged yet, after the next one.
            case later
        }

        let index: Int
        let loadLb: Double?
        let reps: Int?
        let rpe: Double?
        let state: State
        var id: Int { index }
    }

    /// One row of Every session.
    nonisolated struct Row: Hashable, Sendable, Identifiable {
        enum Kind: Hashable, Sendable {
            case session
            /// Far lighter than the sessions around it: no dot, the line passes.
            case light
            /// Today, mid-workout, from the sets logged so far.
            case today
            /// Three weeks or more without the lift.
            case off(weeks: Int)
        }

        let id: String
        let date: Date
        let kind: Kind
        /// The session's estimated max; nil for light and off rows.
        let e1rmLb: Double?
        let topLoadLb: Double?
        let topReps: Int?
        /// A new best estimated max when it was set: a gold dot and the word Record.
        let isRecord: Bool
        /// "Dec 7"; built once with the row, off the main actor, so scrolling formats nothing.
        let day: String
        /// "Mon", "Light", or the year for a session from an earlier year.
        let subtitle: String
        /// What VoiceOver reads for the whole row.
        let spoken: String

        init(
            id: String, date: Date, kind: Kind, e1rmLb: Double?, topLoadLb: Double?, topReps: Int?, isRecord: Bool,
            now: Date = .now
        ) {
            self.id = id
            self.date = date
            self.kind = kind
            self.e1rmLb = e1rmLb
            self.topLoadLb = topLoadLb
            self.topReps = topReps
            self.isRecord = isRecord
            day = date.formatted(.dateTime.month(.abbreviated).day())
            let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
            subtitle =
                kind == .light
                ? String(localized: "Light")
                : date.formatted(thisYear ? .dateTime.weekday(.abbreviated) : .dateTime.year())
            switch kind {
            case .off(let weeks):
                spoken = "\(weeks) weeks off"
            case .light, .session, .today:
                let name = kind == .today ? "Today" : date.formatted(.dateTime.weekday(.wide).month(.wide).day())
                let set = topLoadLb.map { "\(loadLabel($0)) × \(topReps ?? 0)" } ?? ""
                let estimate = e1rmLb.map { ", est. max \(loadLabel($0, whole: true))" } ?? ", light week"
                spoken = "\(name), \(set)\(estimate)\(isRecord ? ", record" : "")"
            }
        }
    }

    /// Set 1 the same for several sessions in a row, with what moves it.
    nonisolated struct Held: Hashable, Sendable {
        let loadLb: Double
        let reps: Int
        let sessions: Int
    }

    /// Sessions shown before All N sessions.
    static let shown = 14
    /// Set 1 held this many sessions or more gets its sentence.
    static let heldFrom = 3
    /// The scale spans at least this share of the value, so a few pounds of
    /// day-to-day swing never looks like a climb or a fall.
    static let minimumSpan = 0.12
    /// A change in estimated max under this share is a day's swing: Level.
    static let levelShare = 0.04

    let lastDate: Date?
    let last: [SetRow]
    let held: Held?
    let rows: [Row]
    /// Estimated max added from the oldest row shown to the newest; nil under two sessions.
    let gainLb: Double?
    let gainSince: Date?
    let scale: ClosedRange<Double>
    /// Where each row's dot sits, worked out once with the log.
    let geometry: DotGeometry
    let total: Int

    /// - Parameters:
    ///   - today: sets logged so far in the workout open now, and its start: mid-workout only.
    ///   - shown: sessions listed before All N sessions.
    init(
        _ history: ExerciseHistory, traits: ExerciseTraits? = nil, today: (sets: [SetInput], date: Date)? = nil,
        shown: Int = Self.shown
    ) {
        let light = history.lightIDs
        let working = history.sessions.filter { !light.contains($0.id) }
        let latest = working.first
        total = history.sessions.count
        lastDate = latest?.date
        let lastSets = latest.map { Self.work($0.sets) } ?? []
        let beforeSets = working.dropFirst().first.map { Self.work($0.sets) }
        if let today {
            last = Self.today(Self.work(today.sets), last: lastSets)
        } else {
            last = Self.compare(lastSets, with: beforeSets)
        }
        held = Self.held(working.map { Self.work($0.sets) })
        var rows = Self.rows(history.sessions, light: light, shown: shown)
        if let today, let traits, let top = Self.top(Self.work(today.sets)),
            let best = E1RM.best(Self.work(today.sets), tracking: traits.tracking, loadingType: traits.loadingType)
        {
            let before = history.sessions.compactMap(\.e1rmLb).max() ?? 0
            rows.insert(
                Row(
                    id: "today", date: today.date, kind: .today, e1rmLb: best.e1rmLb, topLoadLb: top.loadLb,
                    topReps: top.reps, isRecord: before > 0 && best.e1rmLb > before), at: 0)
        }
        self.rows = rows
        let dots = rows.filter { $0.kind == .session || $0.kind == .today }.compactMap { row in
            row.e1rmLb.map { (date: row.date, lb: $0) }
        }
        if dots.count > 1, let newest = dots.first, let oldest = dots.last {
            gainLb = newest.lb - oldest.lb
            gainSince = oldest.date
        } else {
            gainLb = nil
            gainSince = nil
        }
        scale = Self.scale(dots.map(\.lb))
        geometry = DotGeometry(rows: rows, scale: Self.scale(dots.map(\.lb)))
    }

    /// "Set 1 has been 335 × 7 for 4 sessions. 335 × 8 is the next step."
    var heldText: String? {
        guard let held else { return nil }
        let set = "\(loadText(held.loadLb)) × \(held.reps)"
        return
            "Set 1 has been \(set) for \(held.sessions) sessions. \(loadText(held.loadLb)) × \(held.reps + 1) is the next step."
    }

    /// More than a day's swing up.
    var gainIsUp: Bool {
        guard let gainLb, let base = rows.compactMap(\.e1rmLb).last else { return false }
        return gainLb >= base * Self.levelShare
    }

    /// "Up 14 lb since Sep 14.", "Level since Sep 14." under 4% of the max,
    /// or "Down 6 lb since Sep 14."
    var gainText: String? {
        guard let gainLb, let gainSince, let base = rows.compactMap(\.e1rmLb).last else { return nil }
        let day = gainSince.formatted(.dateTime.month(.abbreviated).day())
        if abs(gainLb) < base * Self.levelShare { return "Level since \(day)." }
        let size = loadLabel(abs(gainLb), whole: true)
        return gainLb > 0 ? "Up \(size) since \(day)." : "Down \(size) since \(day)."
    }
}

nonisolated extension LiftLog {
    /// Builds the log off the main actor.
    @concurrent
    static func make(
        _ history: ExerciseHistory, traits: ExerciseTraits?, today: (sets: [SetInput], date: Date)? = nil,
        shown: Int = shown
    ) async -> LiftLog {
        LiftLog(history, traits: traits, today: today, shown: shown)
    }
}
