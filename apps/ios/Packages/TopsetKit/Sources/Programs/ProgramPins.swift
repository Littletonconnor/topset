import DesignSystem
import Foundation

/// A program's weeks as loading pins: a plate for each workout done, gold for one with a new best, and white for
/// those still to do.
struct ProgramPins: Equatable {
    struct Week: Equatable {
        let done: Int
        /// The workouts done with a new best.
        var best = 0
        /// The workouts it asks for.
        let planned: Int
        var isEasy = false
    }

    struct Phase: Equatable {
        let name: String
        let weeks: Int
    }

    let pins: [PlatePins.Pin]
    private let phases: [Phase]

    /// - Parameters:
    ///   - current: the week now, counting from 1; nil before the first or once stopped.
    ///   - ahead: the first week with workouts still to do; nil once there are none.
    ///   - phases: a program's phases, whose weeks `weeks` holds one after another; empty for a program with one.
    init(_ weeks: [Week], current: Int?, ahead: Int?, phases: [Phase] = []) {
        self.phases = phases
        let places = Self.places(weeks.count, phases)
        pins = weeks.enumerated().map { index, week in
            let (phase, own) = places[index]
            let number = index + 1
            return PlatePins.Pin(
                id: "\(number)", label: "\(own)", done: week.done, best: week.best,
                ahead: ahead.map { number >= $0 } == true ? week.planned - week.done : 0,
                spoken: Self.spoken(
                    week, name: Self.name(own, in: phase), isNow: number == current,
                    isAhead: ahead.map { number >= $0 } == true && week.done == 0 && number != current),
                isEasy: week.isEasy, startsGroup: own == 1 && index > 0)
        }
    }

    /// Each phase's name over its own weeks, the one that holds the week shown on.
    func groups(selected: Int?) -> [PlatePins.Names.Group] {
        var before = 0
        return phases.map { phase in
            defer { before += phase.weeks }
            let isOn = selected.map { $0 > before && $0 <= before + phase.weeks } ?? false
            return .init(phase.name, pins: phase.weeks, isOn: isOn)
        }
    }

    /// The phase each week is in and its number there.
    private static func places(_ weeks: Int, _ phases: [Phase]) -> [(phase: Phase?, own: Int)] {
        guard phases.reduce(0, { $0 + $1.weeks }) == weeks, !phases.isEmpty else {
            return (0..<weeks).map { (nil, $0 + 1) }
        }
        return phases.flatMap { phase in (0..<phase.weeks).map { (phase, $0 + 1) } }
    }

    /// "Week 3", or "Build, week 3".
    private static func name(_ week: Int, in phase: Phase?) -> String {
        phase.map { String(localized: "\($0.name), week \(week)") } ?? String(localized: "Week \(week)")
    }

    /// "Week 3, this week, 2 of 5 workouts done, 1 with a new best".
    private static func spoken(_ week: Week, name: String, isNow: Bool, isAhead: Bool) -> String {
        var parts = [name]
        if isNow { parts.append(String(localized: "this week")) }
        if week.isEasy { parts.append(String(localized: "deload")) }
        if !isAhead { parts.append(String(localized: "\(week.done) of \(week.planned) workouts done")) }
        if week.best > 0 { parts.append(String(localized: "\(week.best) with a new best")) }
        return parts.joined(separator: ", ")
    }
}
