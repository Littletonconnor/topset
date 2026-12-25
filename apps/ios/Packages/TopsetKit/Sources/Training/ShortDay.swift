/// A workout cut to the time there is: two hard sets of each lift, the most
/// important lifts first, as many as fit. Time left over gives sets back, the
/// first lift first. Two sets is where the strength gained from one workout
/// starts to level off, so a short day keeps more lifts rather than more sets.
/// Weights, reps and rests stay as planned: going lighter is what costs strength.
public enum ShortDay {
    /// The part of the body a big lift covers. A short day covers what it can of each before it repeats one.
    public enum Region: Hashable, Sendable {
        case push, pull, legs

        /// Nil for a small lift, and for a big one that covers none of the three.
        public init?(movementPattern: String?, mechanic: Mechanic) {
            guard mechanic == .compound else { return nil }
            switch movementPattern {
            case "horizontal_push", "incline_push", "decline_push", "vertical_push", "dip": self = .push
            case "horizontal_pull", "vertical_pull": self = .pull
            case "squat", "hinge", "lunge", "hip_extension", "olympic": self = .legs
            default: return nil
            }
        }
    }

    public struct Lift: Hashable, Sendable {
        public var region: Region?
        /// Trains a muscle the program is bringing up.
        public var isFocus: Bool
        /// Working sets planned, and how many of them are logged.
        public var sets: Int
        public var logged: Int
        /// One set and the rest after it.
        public var secondsPerSet: Int

        public init(region: Region?, isFocus: Bool = false, sets: Int, logged: Int = 0, restSeconds: Int) {
            self.region = region
            self.isFocus = isFocus
            self.sets = sets
            self.logged = logged
            secondsPerSet = ShortDay.setSeconds + restSeconds
        }
    }

    /// Lifting one set.
    public static let setSeconds = 45
    /// Warming up for the first lifts, before any set is logged.
    public static let warmUpSeconds = 240
    /// The hard sets every lift that stays keeps.
    static let keptSets = 2
    /// The times a short day comes in, longest first.
    static let minutes = [60, 40, 30, 25, 20]
    /// The times on offer once the workout is running.
    static let minutesLeft = [40, 30, 20, 15, 10]
    /// A day this short has nothing to cut.
    static let shortest = 25

    /// How long the sets still to do take, warm-up included until the first is logged.
    public static func seconds(_ lifts: [Lift]) -> Int {
        let sets = lifts.reduce(0) { $0 + max(0, $1.sets - $1.logged) * $1.secondsPerSet }
        return sets == 0 ? 0 : sets + warmUp(lifts)
    }

    /// The times worth offering for a day: each shorter than the day itself, none when it is short already.
    public static func choices(_ lifts: [Lift]) -> [Int] {
        let whole = toNearestFive(seconds(lifts))
        return whole <= shortest ? [] : minutes.filter { $0 < whole }
    }

    /// The times worth offering for what is left of a running workout.
    public static func choicesLeft(_ lifts: [Lift]) -> [Int] {
        let left = seconds(lifts)
        return Array(minutesLeft.filter { $0 * 60 < left }.suffix(3))
    }

    /// The working sets each lift keeps in `minutes`, logged ones included; 0 leaves the lift out.
    public static func sets(_ lifts: [Lift], minutes: Int) -> [Int] {
        var room = minutes * 60 - warmUp(lifts)
        var kept = lifts.map(\.logged)
        for index in order(lifts) {
            let sets = max(kept[index], min(keptSets, lifts[index].sets))
            let cost = (sets - kept[index]) * lifts[index].secondsPerSet
            // However short the time, there is one lift to do.
            let isOnlyLift = kept.allSatisfy { $0 == 0 }
            guard cost <= room || isOnlyLift else { break }
            kept[index] = sets
            room -= cost
        }
        giveBack(room, to: &kept, of: lifts)
        return kept
    }

    /// One set at a time, the first lift first, until the next one doesn't fit.
    private static func giveBack(_ room: Int, to kept: inout [Int], of lifts: [Lift]) {
        var room = room
        var gave = true
        while gave {
            gave = false
            for index in lifts.indices where kept[index] > 0 && kept[index] < lifts[index].sets {
                guard lifts[index].secondsPerSet <= room else { return }
                kept[index] += 1
                room -= lifts[index].secondsPerSet
                gave = true
            }
        }
    }

    /// Most important first: a lift already started, the day's first lift, a big
    /// lift for a part of the body nothing before it covers, a muscle being
    /// brought up, then the rest as planned.
    static func order(_ lifts: [Lift]) -> [Int] {
        var left = lifts.indices.filter { lifts[$0].logged == 0 }
        var order = lifts.indices.filter { lifts[$0].logged > 0 }
        var covered = Set(order.compactMap { lifts[$0].region })
        func take(_ index: Int) {
            order.append(index)
            left.removeAll { $0 == index }
            if let region = lifts[index].region { covered.insert(region) }
        }
        if left.first == lifts.startIndex { take(lifts.startIndex) }
        while let next = left.first(where: { lifts[$0].region.map { !covered.contains($0) } ?? false }) { take(next) }
        for index in left where lifts[index].isFocus { take(index) }
        return order + left
    }

    private static func warmUp(_ lifts: [Lift]) -> Int {
        lifts.contains { $0.logged > 0 } ? 0 : warmUpSeconds
    }

    private static func toNearestFive(_ seconds: Int) -> Int {
        Int((Double(seconds) / 300).rounded()) * 5
    }

    /// "~55 min": the day to the nearest 5 minutes, warm-up included.
    public static func wholeMinutes(_ lifts: [Lift]) -> Int { max(5, toNearestFive(seconds(lifts))) }
}
