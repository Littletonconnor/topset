import Contracts
import Foundation
import Training

/// From your last 4 weeks: a program made from what the lifter already does,
/// imported or logged, by rules and no AI. Workouts with mostly the same
/// lifts are one day; the days done most become the program's days, as many
/// as they trained a week. Each day keeps the lifts done in at least half of
/// its workouts, in the newest one's order, at their usual sets and reps, on
/// the weekday they were usually done. The lifter reviews it like any draft.
public enum ProgramFromHistory {
    /// One workout's working sets, by lift, in the order done.
    public struct Session: Sendable {
        public var date: Date
        public var weekday: Weekday
        public var lifts: [Lift]

        public init(date: Date, weekday: Weekday, lifts: [Lift]) {
            self.date = date
            self.weekday = weekday
            self.lifts = lifts
        }
    }

    public struct Lift: Sendable {
        public var exerciseID: String
        public var sets: [SetInput]

        public init(exerciseID: String, sets: [SetInput]) {
            self.exerciseID = exerciseID
            self.sets = sets
        }
    }

    /// Fewer workouts than this say too little about a week.
    public static let minSessions = 3
    /// The window, back from the newest workout.
    static let windowDays = 28
    /// Two workouts sharing at least this share of their lifts are the same day.
    static let sameDay = 0.5

    /// The program, or nil with too few workouts to go on.
    public static func build(
        _ sessions: [Session], goal: Goal, experience: Experience, rest: (compound: Int, isolation: Int) = (150, 90)
    ) -> ProgramSpec? {
        let recent = window(sessions)
        guard recent.count >= minSessions else { return nil }
        let groups = Array(group(recent).prefix(perWeek(recent)))
        var days = groups.map { day($0, rest: rest) }.filter { !$0.prescriptions.isEmpty }
        guard !days.isEmpty else { return nil }
        let weekdays = days.compactMap(\.weekday)
        let setDays = Set(weekdays).count == days.count
        if setDays {
            days.sort { ($0.weekday ?? .mon) < ($1.weekday ?? .mon) }
        } else {
            for index in days.indices { days[index].weekday = nil }
        }
        for index in days.indices { days[index].name = String(localized: "Day \(index + 1)") }
        let deload = experience == .new ? nil : PlanDeload(weeks: [6])
        return ProgramSpec(
            name: String(localized: "Your last 4 weeks"), goal: goal.rawValue, weeks: 6, deload: deload,
            schedule: setDays ? .setDays : .anyDays, progression: .double(), days: PlanKeys.assigningKeys(days))
    }

    /// Workouts in the 4 weeks up to the newest, newest first, with at least one lift.
    static func window(_ sessions: [Session]) -> [Session] {
        let sorted = sessions.filter { !$0.lifts.isEmpty }.sorted { $0.date > $1.date }
        guard let newest = sorted.first?.date else { return [] }
        let start = newest.addingTimeInterval(-Double(windowDays) * 86_400)
        return sorted.filter { $0.date > start }
    }

    /// Workouts a week across the window, 1 to 6.
    static func perWeek(_ sessions: [Session]) -> Int {
        guard let newest = sessions.first?.date, let oldest = sessions.last?.date else { return 1 }
        let weeks = max(1, (newest.timeIntervalSince(oldest) / 86_400 / 7).rounded(.up))
        return min(6, max(1, Int((Double(sessions.count) / weeks).rounded())))
    }

    /// Workouts with mostly the same lifts, the most done first; ties go to the newest.
    static func group(_ sessions: [Session]) -> [[Session]] {
        var groups: [(lifts: Set<String>, sessions: [Session])] = []
        for session in sessions {
            let lifts = Set(session.lifts.map(\.exerciseID))
            if let index = groups.firstIndex(where: { overlap($0.lifts, lifts) >= sameDay }) {
                groups[index].sessions.append(session)
                groups[index].lifts.formUnion(lifts)
            } else {
                groups.append((lifts, [session]))
            }
        }
        return groups.enumerated()
            .sorted { ($0.element.sessions.count, -$0.offset) > ($1.element.sessions.count, -$1.offset) }
            .map(\.element.sessions)
    }

    static func overlap(_ lhs: Set<String>, _ rhs: Set<String>) -> Double {
        let union = lhs.union(rhs).count
        return union == 0 ? 0 : Double(lhs.intersection(rhs).count) / Double(union)
    }

    /// One day from its workouts (newest first): the lifts in at least half of
    /// them, on the weekday done most.
    static func day(_ sessions: [Session], rest: (compound: Int, isolation: Int)) -> ProgramDay {
        var order: [String] = []
        var byLift: [String: [[SetInput]]] = [:]
        for session in sessions {
            for lift in session.lifts {
                if byLift[lift.exerciseID] == nil { order.append(lift.exerciseID) }
                byLift[lift.exerciseID, default: []].append(lift.sets)
            }
        }
        let needed = (sessions.count + 1) / 2
        let prescriptions = order.compactMap { id -> Prescription? in
            guard let done = byLift[id], done.count >= needed else { return nil }
            return prescription(id, done: done, rest: rest)
        }
        let counts = Dictionary(grouping: sessions, by: \.weekday).mapValues(\.count)
        let weekday = counts.max { ($0.value, -$0.key.number) < ($1.value, -$1.key.number) }?.key
        return ProgramDay(dayKey: "", name: "", weekday: weekday, prescriptions: prescriptions)
    }

    /// The usual number of working sets, reps from the usual to 2 more, and
    /// the usual RPE (8 when none was logged). Nil for a lift logged without reps.
    static func prescription(_ id: String, done: [[SetInput]], rest: (compound: Int, isolation: Int)) -> Prescription? {
        let reps = done.flatMap { $0.compactMap(\.reps) }.filter { $0 > 0 }
        guard !reps.isEmpty else { return nil }
        let sets = min(6, max(1, median(done.map(\.count))))
        let low = Double(median(reps))
        let rpes = done.flatMap { $0.compactMap(\.rpe) }
        let rpe = rpes.isEmpty ? 8 : min(9, max(6, Double(median(rpes.map { Int($0.rounded()) }))))
        let compound = Catalog.exercise(id)?.mechanic != .isolation
        return Prescription(
            slotKey: "", exerciseID: id, sets: sets, reps: WireRange(min: low, max: low + 2), target: .rpe,
            rpe: WireRange(min: rpe, max: rpe), restSeconds: compound ? rest.compound : rest.isolation)
    }

    static func median(_ values: [Int]) -> Int {
        let sorted = values.sorted()
        return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
    }
}
