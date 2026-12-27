// Adherence: what was done against what the program planned. A logged session
// fulfils a planned one with the same day_key in the same week: the program's
// week when `weekFrom` is given, else the calendar week.
// Ported from packages/training/src/adherence.ts.

/// One planned workout, from the program version in force that week.
public struct PlannedSessionInput: Codable, Hashable, Sendable {
    public var localDate: String
    public var dayKey: String
    public var name: String
    /// Working sets planned, warm-ups excluded.
    public var setsPlanned: Int

    public init(localDate: String, dayKey: String, name: String, setsPlanned: Int) {
        self.localDate = localDate
        self.dayKey = dayKey
        self.name = name
        self.setsPlanned = setsPlanned
    }
}

public struct Adherence: Codable, Hashable, Sendable {
    public var sessionsDone: Int
    public var sessionsPlanned: Int
    public var setsDone: Int
    public var setsPlanned: Int
    /// Sets done ÷ planned, whole percent, at most 100. nil with nothing planned.
    public var pct: Int?
    /// "57 of 58 sets (98%)", or "12 sets" with no plan.
    public var display: String
    /// Planned sessions that are due and weren't done, in date order.
    public var missed: [String]

    /// One exercise's working sets with work in them. A side-logged row is
    /// half a set. A mini set or drop after a set is part of it and adds none;
    /// one with no set before it counts as a set of its own.
    public static func setsDone(_ sets: [SetInput]) -> Double {
        var done = 0.0
        var afterSet = false
        for set in sets {
            let part = set.type.isPart && afterSet
            afterSet = afterSet || (set.type != .warmup && !set.type.isPart)
            guard set.type != .warmup, !part, SetMath.didWork(set) else { continue }
            done += set.side == nil ? 1 : 0.5
        }
        return done
    }

    /// Sets count only in sessions that fulfilled a planned one, so an extra
    /// ad-hoc workout can't hide a missed day. A planned day is due once it
    /// has passed or once it's logged, so today's isn't missed yet.
    /// - Parameter weekFrom: The program's first day, so its weeks pair planned
    ///   and logged days; nil, weeks start Monday.
    public init(
        planned: [PlannedSessionInput], sessions: [SessionInput], from: String, to: String, asOf: String,
        weekFrom: String? = nil
    ) {
        let plan = planned.filter { $0.localDate >= from && $0.localDate <= to }.stableSorted { $0.localDate }
        let logged = sessions.filter {
            ($0.status ?? .completed) == .completed && $0.localDate >= from && $0.localDate <= to
        }
        .stableSorted { $0.localDate }
        guard !plan.isEmpty else {
            let done = Int(roundHalfUp(logged.reduce(0) { $0 + Self.sessionSets($1) }))
            self.init(
                sessionsDone: logged.count, sessionsPlanned: 0, setsDone: done, setsPlanned: 0, pct: nil,
                display: done == 1 ? "1 set" : "\(done) sets", missed: [])
            return
        }
        let matched = Self.match(plan, logged.filter { $0.dayKey != nil }, weekFrom: weekFrom)
        let due = plan.indices.filter { matched[$0] != nil || plan[$0].localDate < asOf }
        var setsPlanned = 0
        var done = 0.0
        for index in due {
            setsPlanned += plan[index].setsPlanned
            if let session = matched[index] { done += Self.sessionSets(session) }
        }
        let whole = Int(roundHalfUp(done))
        let pct = setsPlanned == 0 ? nil : min(100, (200 * whole + setsPlanned) / (2 * setsPlanned))
        self.init(
            sessionsDone: matched.count,
            sessionsPlanned: due.count,
            setsDone: whole,
            setsPlanned: setsPlanned,
            pct: pct,
            display: pct.map { "\(whole) of \(setsPlanned) sets (\($0)%)" } ?? (whole == 1 ? "1 set" : "\(whole) sets"),
            missed: due.filter { matched[$0] == nil }.map { plan[$0].name }
        )
    }

    init(
        sessionsDone: Int, sessionsPlanned: Int, setsDone: Int, setsPlanned: Int, pct: Int?, display: String,
        missed: [String]
    ) {
        self.sessionsDone = sessionsDone
        self.sessionsPlanned = sessionsPlanned
        self.setsDone = setsDone
        self.setsPlanned = setsPlanned
        self.pct = pct
        self.display = display
        self.missed = missed
    }

    private static func sessionSets(_ session: SessionInput) -> Double {
        session.exercises.reduce(0) { $0 + setsDone($1.sets) }
    }

    /// Pairs each logged program session with the first open planned session
    /// of its week and day. Keyed by index into `plan`.
    private static func match(
        _ plan: [PlannedSessionInput], _ sessions: [SessionInput], weekFrom: String?
    ) -> [Int: SessionInput] {
        let weekOf = { (date: String) in weekFrom.map { LocalDay.weekStart(date, from: $0) } ?? LocalDay.weekStart(date)
        }
        var matched: [Int: SessionInput] = [:]
        for session in sessions {
            let week = weekOf(session.localDate)
            let slot = plan.indices.first {
                matched[$0] == nil && plan[$0].dayKey == session.dayKey && weekOf(plan[$0].localDate) == week
            }
            if let slot { matched[slot] = session }
        }
        return matched
    }
}

extension Array {
    /// Sorted by a key, keeping input order for equal keys, as JavaScript's sort does.
    func stableSorted(by key: (Element) -> String) -> [Element] {
        enumerated().sorted {
            key($0.element) == key($1.element) ? $0.offset < $1.offset : key($0.element) < key($1.element)
        }
        .map(\.element)
    }
}
