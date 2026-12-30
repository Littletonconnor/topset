import Foundation
import Training

/// The running workout as the Watch holds it: what the phone sent, small
/// enough to send again after every change. The phone works out the plan and
/// the order; the Watch only finds its place in it.
public struct WorkoutCopy: Codable, Hashable, Sendable, Identifiable {
    /// One lift: how its sets read and what they need.
    public struct Lift: Codable, Hashable, Sendable, Identifiable {
        public var id: String
        /// What it is in the catalog; nil from a phone that didn't say.
        public var exerciseID: String?
        public var name: String
        public var tracking: Tracking
        public var loadMode: LoadMode
        public var scale: DistanceUnit
        public var loadingType: LoadingType
        /// "A", "B": its place in its superset; nil on its own.
        public var place: String?
        public var rpe: Bounds?
        /// The gym as this lift meets it, when its bar or stack isn't the gym's own.
        public var gym: GymInput?

        public init(
            id: String, name: String, tracking: Tracking = .weightReps, loadMode: LoadMode = .weight,
            scale: DistanceUnit = .short, loadingType: LoadingType = .barbell
        ) {
            self.id = id
            self.name = name
            self.tracking = tracking
            self.loadMode = loadMode
            self.scale = scale
            self.loadingType = loadingType
        }

        /// The numbers its sets log.
        public var columns: SetColumns { SetColumns(tracking: tracking, loadMode: loadMode, scale: scale) }
    }

    /// One set, planned or logged.
    public struct Row: Codable, Hashable, Sendable, Identifiable {
        public var id: String
        public var liftID: String
        public var figure: SetInput
        /// When it was logged; nil while it is only planned.
        public var loggedAt: Date?
        /// The rest after it, as long as its block has a set left.
        public var restSeconds: Int
        /// Whether the lifter is asked how hard it was.
        public var asksEffort: Bool

        public init(
            id: String, liftID: String, figure: SetInput, loggedAt: Date? = nil, restSeconds: Int = 0,
            asksEffort: Bool = false
        ) {
            self.id = id
            self.liftID = liftID
            self.figure = figure
            self.loggedAt = loggedAt
            self.restSeconds = restSeconds
            self.asksEffort = asksEffort
        }

        public var isLogged: Bool { loggedAt != nil }
    }

    public var id: String
    public var name: String
    public var startedAt: Date
    public var lifts: [Lift]
    /// The sets in the order they are done: one block per lift, or per superset.
    public var blocks: [[Row]]
    public var restEndsAt: Date?
    /// The length the running rest started with, for its ring.
    public var restSeconds: Int

    public init(id: String, name: String, startedAt: Date, lifts: [Lift], blocks: [[Row]]) {
        self.id = id
        self.name = name
        self.startedAt = startedAt
        self.lifts = lifts
        self.blocks = blocks
        restSeconds = 0
    }
}

extension WorkoutCopy {
    public var rows: [Row] { blocks.flatMap(\.self) }

    public func lift(_ id: String) -> Lift? { lifts.first { $0.id == id } }

    public func row(_ id: String) -> Row? { rows.first { $0.id == id } }

    /// The set logged last. On a tie the later one in the workout.
    public var lastLogged: Row? {
        rows.reduce(nil as Row?) { best, row in
            guard let at = row.loggedAt else { return best }
            return at >= (best?.loggedAt ?? .distantPast) ? row : best
        }
    }

    /// The set to do now: the next one of the lift or superset last worked
    /// on, else the first one left.
    public var next: Row? {
        let last = lastLogged?.id
        let working = blocks.first { block in block.contains { $0.id == last } }
        return working.flatMap(Self.firstToDo) ?? blocks.lazy.compactMap(Self.firstToDo).first
    }

    /// The sets that count: done, against every one but the warm-ups passed by.
    public var progress: (done: Int, total: Int) {
        let counted = blocks.flatMap { block in block.filter { !Self.isPassed($0, in: block) } }
        return (rows.count(where: \.isLogged), counted.count)
    }

    /// True once a working set is logged: before that, finishing keeps nothing.
    public var hasWorkingSet: Bool { rows.contains { $0.isLogged && $0.figure.type.isWork } }

    /// Where a set stands in its lift, for its title.
    public func place(of row: Row) -> SetPlace {
        let same = rows.filter { $0.liftID == row.liftID }
        switch row.figure.type {
        case .mini: return SetPlace(kind: .mini)
        case .drop: return SetPlace(kind: .drop)
        case .warmup, .working, .failure:
            let warmUp = row.figure.type == .warmup
            let alike = same.filter { warmUp ? $0.figure.type == .warmup : $0.figure.type.isWork }
            let number = (alike.firstIndex { $0.id == row.id } ?? 0) + 1
            return SetPlace(
                kind: warmUp ? .warmUp : .working, number: number, count: alike.count,
                letter: lift(row.liftID)?.place)
        }
    }

    static func firstToDo(in block: [Row]) -> Row? {
        block.first { !$0.isLogged && !isPassed($0, in: block) }
    }

    /// A warm-up the lifter went past: a working set of its block is logged.
    static func isPassed(_ row: Row, in block: [Row]) -> Bool {
        row.figure.type == .warmup && !row.isLogged && block.contains { $0.isLogged && $0.figure.type.isWork }
    }
}

/// "Set 2 of 3", in parts: the Watch puts it into words.
public struct SetPlace: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case warmUp
        case working
        case mini
        case drop
    }

    public var kind: Kind
    public var number: Int
    public var count: Int
    /// Its lift's letter in a superset.
    public var letter: String?

    public init(kind: Kind, number: Int = 1, count: Int = 1, letter: String? = nil) {
        self.kind = kind
        self.number = number
        self.count = count
        self.letter = letter
    }
}
