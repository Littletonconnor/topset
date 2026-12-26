/// What one muscle did on each number of sets a week it has been trained on,
/// and the number that worked best. On average more sets build more, but
/// lifters differ, and trained ones who kept their usual sets have grown as
/// well as those who added more. So this reads the lifter's own log, and only
/// speaks when the difference is bigger than the noise in it.
public struct OwnSets: Codable, Hashable, Sendable {
    /// Weeks in a row on about the same sets.
    public struct Stretch: Codable, Hashable, Sendable {
        /// Sets a week, to the nearest whole one.
        public var sets: Int
        /// The first and last days of its weeks.
        public var from: String
        public var to: String
        /// What the lift's estimated max gained in a month.
        public var lbMonth: Double
        /// How far that could be out from good and bad days alone.
        var doubt: Double
    }

    public enum Verdict: String, Codable, Hashable, Sendable {
        /// This number beat the one the lifter is on.
        case best
        /// Fewer sets did just as well.
        case enough
    }

    /// A week's sets of the muscle.
    public struct Week: Hashable, Sendable {
        /// Its Monday.
        public var weekOf: String
        public var sets: Double

        public init(weekOf: String, sets: Double) {
            self.weekOf = weekOf
            self.sets = sets
        }
    }

    /// One of the muscle's lifts: its best estimated max each day, oldest first.
    public struct Lift: Hashable, Sendable {
        public var exerciseID: String
        public var points: [PacePoint]

        public init(exerciseID: String, points: [PacePoint]) {
            self.exerciseID = exerciseID
            self.points = points
        }
    }

    public var group: MuscleGroup
    /// The lift the gains are measured on: one lift throughout, so they compare.
    public var exerciseID: String
    /// Oldest first.
    public var stretches: [Stretch]

    /// The most sets a week one change gives back, and takes away.
    static let mostAdded = 4.0
    static let mostRemoved = 6.0
    /// Within this many sets, two weeks count as the same number.
    static let same = 1.5
    /// Gains slow down with time, so an older stretch has to have gained this many times as much.
    static let olderMargin = 2.0
    /// A smaller difference than this a month is no difference.
    static let leastLb = 1.0
    /// "Fewer did as well" only holds between stretches close in time: a year ago, everything gained faster.
    static let closeDays = 84

    /// Nil until one lift has been trained through two different numbers of sets.
    /// - Parameters:
    ///   - weeks: every finished week, oldest first, without lighter ones.
    ///   - weighIns: a stretch in which body weight fell quickly is left out, because the lost weight explains it.
    public static func read(
        _ group: MuscleGroup, weeks: [Week], lifts: [Lift], weighIns: [BodyEntry] = []
    ) -> OwnSets? {
        let spans = spans(weeks).filter { !isLosing($0, weighIns) }
        let read = lifts.map { lift in
            OwnSets(
                group: group, exerciseID: lift.exerciseID,
                stretches: spans.compactMap { stretch($0, points: lift.points) })
        }
        let best = read.enumerated().max { left, right in
            let more = right.element.stretches.count - left.element.stretches.count
            // The first lift given wins a tie.
            return more == 0 ? left.offset > right.offset : more > 0
        }?.element
        guard let best, best.levels > 1 else { return nil }
        return best
    }

    /// How many different numbers of sets there are.
    private var levels: Int { Set(stretches.map(\.sets)).count }

    /// The last stretch on about this many sets a week.
    public func stretch(near sets: Double) -> Stretch? {
        stretches.last { abs(Double($0.sets) - sets) <= Self.same }
    }

    /// The number to go back to from the `planned` sets a week, and why; nil
    /// when the lifter is on it already, or the log can't tell.
    public func answer(planned: Double, band: Bounds) -> (stretch: Stretch, verdict: Verdict)? {
        guard let now = stretch(near: planned) else { return nil }
        let others = stretches.filter { other in
            let change = Double(other.sets) - planned
            return abs(change) > Self.same && change <= Self.mostAdded && -change <= Self.mostRemoved
                && Double(other.sets) >= band.min && Double(other.sets) <= band.max && other.lbMonth >= Self.leastLb
                // Tried twice, the last time counts.
                && stretch(near: Double(other.sets)) == other
        }
        if let best = others.filter({ $0.beats(now) }).max(by: { $0.lbMonth < $1.lbMonth }) { return (best, .best) }
        // Fewer sets win a tie: the same gain for less work.
        return others.filter { Double($0.sets) < planned && $0.isClose(to: now) && $0.matches(now) }
            .min { $0.sets < $1.sets }.map { ($0, .enough) }
    }
}

extension OwnSets.Stretch {
    /// Clearly more than the other: past the noise in both, and by far when it is the older one.
    func beats(_ other: OwnSets.Stretch) -> Bool {
        let ahead = lbMonth - other.lbMonth
        guard ahead >= OwnSets.leastLb, ahead > noise(with: other) else { return false }
        return from > other.from || lbMonth >= OwnSets.olderMargin * other.lbMonth
    }

    /// As good as the other, in numbers steady enough to say so.
    func matches(_ other: OwnSets.Stretch) -> Bool {
        other.lbMonth < lbMonth + OwnSets.leastLb / 2 && noise(with: other) <= max(OwnSets.leastLb, lbMonth / 2)
    }

    func isClose(to other: OwnSets.Stretch) -> Bool {
        max(LocalDay.daysBetween(to, other.from), LocalDay.daysBetween(other.to, from)) <= OwnSets.closeDays
    }

    private func noise(with other: OwnSets.Stretch) -> Double {
        (doubt * doubt + other.doubt * other.doubt).squareRoot()
    }
}
