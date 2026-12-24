import Contracts
import Foundation
import Training

/// What a new block is for, from the Your block form on Ask your AI:
/// goal, up to two muscles to bring up, the week, the session
/// length, how many weeks and whether to keep the lifter's main lifts. Filled
/// in from the profile; a change here shapes this block only. The
/// choices write the prompt for the lifter's AI.
public struct BlockChoices: Hashable, Sendable {
    /// A muscle the lifter can bring up: first in its sessions, more sets a week.
    public enum Focus: String, CaseIterable, Hashable, Sendable, Identifiable {
        case chest, back
        case sideDelts = "side_delts"
        case rearDelts = "rear_delts"
        case biceps, triceps, quads, hamstrings, glutes, calves

        public var id: String { rawValue }

        /// The muscles it trains, the one a plan's `focus` names first: the
        /// catalog splits the back into lats and upper back.
        var muscles: [Muscle] {
            switch self {
            case .chest: [.chest]
            case .back: [.lats, .upperBack]
            case .sideDelts: [.sideDelts]
            case .rearDelts: [.rearDelts]
            case .biceps: [.biceps]
            case .triceps: [.triceps]
            case .quads: [.quads]
            case .hamstrings: [.hamstrings]
            case .glutes: [.glutes]
            case .calves: [.calves]
            }
        }

        /// The muscle group it belongs to, whose lift stands for it in a picture.
        public var group: MuscleGroup {
            switch self {
            case .chest: .chest
            case .back: .back
            case .sideDelts, .rearDelts: .shoulders
            case .biceps, .triceps: .arms
            case .quads: .quads
            case .hamstrings: .hamstrings
            case .glutes: .glutes
            case .calves: .calves
            }
        }

        /// The lift that pictures it.
        public var liftID: String {
            muscles.first.flatMap { ReadyPrograms.focusLifts[$0] } ?? group.liftID
        }

        /// "Side delts".
        public var name: String {
            switch self {
            case .chest: String(localized: "Chest")
            case .back: String(localized: "Back")
            case .sideDelts: String(localized: "Side delts")
            case .rearDelts: String(localized: "Rear delts")
            case .biceps: String(localized: "Biceps")
            case .triceps: String(localized: "Triceps")
            case .quads: String(localized: "Quads")
            case .hamstrings: String(localized: "Hamstrings")
            case .glutes: String(localized: "Glutes")
            case .calves: String(localized: "Calves")
            }
        }
    }

    /// Keep the lifts the lifter already logs, or start from Topset's picks.
    public enum Exercises: String, CaseIterable, Hashable, Sendable {
        case keep, fresh
    }

    /// At most this many muscles to bring up at once.
    public static let maxFocus = 2
    /// Extra weekly sets a muscle to bring up starts with: still under the 20 cap.
    public static let focusSets = 4
    /// Weeks a block may run, the last one a deload.
    public static let weekOptions = Array(4...8)
    public static let minuteOptions = [30, 45, 60, 75, 90]
    /// Five weeks that build, then a deload.
    public static let defaultWeeks = 6

    public var goal: Goal
    public var focus: [Focus]
    public var weekdays: [Weekday]
    /// Nil for no limit.
    public var sessionMinutes: Int?
    public var weeks: Int
    public var exercises: Exercises

    public init(
        goal: Goal, focus: [Focus] = [], weekdays: [Weekday], sessionMinutes: Int? = nil,
        weeks: Int = Self.defaultWeeks, exercises: Exercises = .keep
    ) {
        self.goal = goal
        self.focus = Array(focus.prefix(Self.maxFocus))
        self.weekdays = weekdays.sorted()
        self.sessionMinutes = sessionMinutes
        self.weeks = min(Self.weekOptions.last ?? 8, max(Self.weekOptions.first ?? 4, weeks))
        self.exercises = exercises
    }

    /// Four days a week, when setup left the days out.
    public static let defaultWeekdays: [Weekday] = [.mon, .wed, .thu, .sat]

    /// The lifter's goal, training days and session length from setup and
    /// Settings; four days when setup left the days out, so the form always
    /// shows a week to change.
    public init(athlete: Athlete?) {
        let days = athlete?.trainingDays ?? []
        self.init(
            goal: athlete?.goal ?? .general, weekdays: days.isEmpty ? Self.defaultWeekdays : days,
            sessionMinutes: athlete?.sessionMinutes)
    }

    /// Adds a muscle to bring up, or takes it off; never more than two.
    public mutating func toggle(_ muscle: Focus) {
        if let index = focus.firstIndex(of: muscle) {
            focus.remove(at: index)
        } else if focus.count < Self.maxFocus {
            focus.append(muscle)
        }
    }

    /// Adds a training day or takes it off.
    public mutating func toggle(_ day: Weekday) {
        if weekdays.contains(day) { weekdays.removeAll { $0 == day } } else { weekdays = (weekdays + [day]).sorted() }
    }

    /// "Chest and side delts", or nil with nothing to bring up.
    public var focusText: String? {
        guard !focus.isEmpty else { return nil }
        let names = focus.map(\.name)
        return names.count == 1 ? names[0] : "\(names[0]) and \(names[1].lowercased())"
    }

    /// Weeks that build before the deload week.
    public var buildWeeks: Int { weeks - 1 }
}
