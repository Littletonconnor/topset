// A run or walk the phone tracks live: GPS fixes become distance, pauses come
// out of the time, heart rate readings are kept for the splits, and climb adds
// up the rises. Pure, so the live screen and its tests share it.

import Foundation

/// The running sum of a tracked run or walk. Times are moving time: seconds
/// from the start with every pause taken out.
public struct RunTrack: Sendable {
    /// Fixes less sure than this are left out: a city block of error would add
    /// distance nobody ran.
    public static let worstAccuracy = 30.0
    /// Faster than any runner (about 27 mph): a jump like that is a bad fix.
    public static let fastestSpeed = 12.0
    /// Rises smaller than this are GPS noise, not climb.
    static let climbStep = 3.0

    public let startedAt: Date
    /// A mile or a km, for the last whole split.
    public let unitMetres: Double
    /// The time of the last whole mile (or km), kept as fixes arrive so a
    /// screen reading it once a second does no work.
    public private(set) var lastSplitSeconds: Double?
    /// Whole miles (or km) timed so far; it moves on with `lastSplitSeconds`.
    public private(set) var splitsDone = 0
    private var splitBoundary: Double
    private var splitStartedAt = 0.0
    public private(set) var metres = 0.0
    public private(set) var climb = 0.0
    public private(set) var samples: [RunSplitter.Distance] = []
    /// The metres covered up to and including each sample, so averages read in log time.
    private var covered: [Double] = []
    public internal(set) var beats: [RunSplitter.Beat] = []
    public private(set) var pausedAt: Date?
    private var pausedSeconds = 0.0
    private var last: Fix?
    /// Fixes in a row too far from `last` to be run. After a few, `last` was
    /// the bad one (a first fix off by a block), so the newest takes its place.
    private var jumps = 0
    static let jumpsBeforeReanchor = 3
    private var floor: Double?
    /// The route so far, one line per stretch between pauses, for the map.
    public private(set) var route: [[Point]] = []
    /// When the last fix good enough to keep arrived.
    private var lastGoodFixAt: Date?

    /// Mile time now looks back this many seconds of moving.
    public static let recentWindow = 30.0
    /// No good fix for this long, while moving, is a weak signal.
    static let weakAfter = 10.0

    /// On a treadmill the distance is steps times this stride; nil outside,
    /// where GPS measures it.
    public let stride: StepStride?
    /// Steps counted while moving.
    public internal(set) var steps = 0
    /// The last pedometer reading, to take the next one's steps from.
    var lastStep: StepMark?
    var lastStepAt: Date?
    /// On a treadmill, the belt's pace: it carries the distance over gaps in the steps.
    var belt = TreadmillGround()
    /// Steps and GPS metres building up to the next outdoor stretch.
    var window = StepWindow()
    /// Outdoor stretches with good GPS, to learn the stride from.
    public internal(set) var stretches: [StepStride.Stretch] = []
    /// The next pedometer reading covers time the app was closed: count it, learn nothing.
    var skipsStretch = false
    /// Fixes up to here fall in time the lifter's steps already covered.
    private var coveredUntil: Date?

    public init(startedAt: Date, unitMetres: Double, stride: StepStride? = nil) {
        self.startedAt = startedAt
        self.unitMetres = unitMetres
        self.stride = stride
        splitBoundary = unitMetres
    }

    public var isPaused: Bool { pausedAt != nil }

    /// Where a clock counting up from zero would have started, for a timer the
    /// system draws. It moves only when a pause ends.
    public var clockStart: Date { startedAt.addingTimeInterval(pausedSeconds) }

    /// Moving time at `date`: pauses so far, and the one running now, left out.
    public func seconds(at date: Date) -> Double {
        let end = pausedAt ?? date
        return max(0, end.timeIntervalSince(startedAt) - pausedSeconds)
    }

    public mutating func pause(at date: Date) {
        guard pausedAt == nil else { return }
        pausedAt = date
    }

    /// The first fix after a pause starts a new line, so walking back to where
    /// the pause began adds nothing.
    public mutating func resume(at date: Date) {
        guard let pausedAt else { return }
        pausedSeconds += max(0, date.timeIntervalSince(pausedAt))
        self.pausedAt = nil
        last = nil
        jumps = 0
        lastGoodFixAt = date
        lastStepAt = date
        window = StepWindow()
        // Steps taken while paused stay out: the next reading counts from here.
        let now = offset(date)
        lastStep?.at = now
        belt.filled = 0
    }

    /// Adds a GPS fix. Ignored while paused, when unsure, out of order, or
    /// when it would mean running faster than anyone can.
    public mutating func add(_ fix: Fix) {
        guard pausedAt == nil, fix.accuracy >= 0, fix.accuracy <= Self.worstAccuracy, fix.at >= startedAt else {
            return
        }
        if let coveredUntil, fix.at <= coveredUntil { return }
        defer { addClimb(fix.altitude) }
        lastGoodFixAt = fix.at
        guard let last else {
            self.last = fix
            route.append([Point(latitude: fix.latitude, longitude: fix.longitude)])
            return
        }
        let elapsed = fix.at.timeIntervalSince(last.at)
        guard elapsed > 0 else { return }
        let step = Self.metres(from: last, to: fix)
        guard step / elapsed <= Self.fastestSpeed else {
            jumps += 1
            if jumps >= Self.jumpsBeforeReanchor {
                self.last = fix
                jumps = 0
                route.append([Point(latitude: fix.latitude, longitude: fix.longitude)])
            }
            return
        }
        jumps = 0
        self.last = fix
        guard step > 0 else { return }
        route[route.count - 1].append(Point(latitude: fix.latitude, longitude: fix.longitude))
        add(RunSplitter.Distance(start: offset(last.at), end: offset(fix.at), metres: step))
    }

    /// The next fix after `date` starts a new line; earlier ones are left out.
    mutating func startNewLine(after date: Date) {
        last = nil
        jumps = 0
        lastGoodFixAt = date
        coveredUntil = date
    }

    /// Adds ground covered, from GPS or from steps.
    mutating func add(_ sample: RunSplitter.Distance) {
        noteSplits(sample)
        metres += sample.metres
        samples.append(sample)
        covered.append(metres)
    }

    /// Stretches or shrinks everything covered so far to `total` metres, and times the miles again.
    mutating func rescale(to total: Double) {
        guard metres > 0 else { return }
        let ratio = total / metres
        let before = samples
        (metres, samples, covered) = (0, [], [])
        lastSplitSeconds = nil
        splitsDone = 0
        splitStartedAt = 0
        splitBoundary = unitMetres
        for var sample in before {
            sample.metres *= ratio
            add(sample)
        }
    }

    /// Moves the last whole split on when a sample crosses a mile (or km),
    /// sharing the sample by time the way `RunSplitter` does.
    private mutating func noteSplits(_ sample: RunSplitter.Distance) {
        guard unitMetres > 0 else { return }
        var covered = metres
        var left = sample.metres
        var from = sample.start
        while left > 0, covered + left >= splitBoundary {
            let needed = splitBoundary - covered
            let at = from + (sample.end - from) * (needed / left)
            lastSplitSeconds = (at - splitStartedAt).rounded()
            splitStartedAt = at
            splitsDone += 1
            covered = splitBoundary
            left -= needed
            from = at
            splitBoundary += unitMetres
        }
    }

    public func splits(unitMetres: Double) -> [RunSplitter.Split] {
        RunSplitter.splits(samples, beats: beats, unitMetres: unitMetres)
    }

    func offset(_ date: Date) -> Double {
        max(0, date.timeIntervalSince(startedAt) - pausedSeconds)
    }
}

// Heart rate from what the lifter wears, and climb from the GPS altitude.
extension RunTrack {
    fileprivate mutating func addClimb(_ altitude: Double?) {
        guard let altitude else { return }
        guard let base = floor else {
            floor = altitude
            return
        }
        if altitude < base {
            floor = altitude
        } else if altitude - base >= Self.climbStep {
            climb += altitude - base
            floor = altitude
        }
    }
}

// What the live screen reads each second.
extension RunTrack {
    /// No usable GPS fix for a while, so distance has stopped adding up.
    public func weakSignal(at date: Date) -> Bool {
        guard pausedAt == nil else { return false }
        return date.timeIntervalSince(lastGoodFixAt ?? startedAt) > Self.weakAfter
    }

    /// Seconds per mile (or km) over the last `recentWindow` seconds of moving,
    /// or nil when too little ground was covered to say (standing still). The
    /// window ends at the last distance that arrived by `date`, not at `date`:
    /// steps and fixes come in bursts, and a window sliding on between them
    /// would make the figure swing with every burst.
    public func recentPace(at date: Date) -> Double? {
        guard unitMetres > 0 else { return nil }
        let now = seconds(at: date)
        guard let end = samples.last(where: { $0.end <= now })?.end, now - end <= Self.recentWindow else {
            return nil
        }
        let from = end - Self.recentWindow
        guard from >= 0 else { return nil }
        var covered = 0.0
        for sample in samples.reversed() where sample.end <= end {
            if sample.end <= from { break }
            let share = sample.start >= from ? 1 : (sample.end - from) / max(sample.end - sample.start, 0.001)
            covered += sample.metres * share
        }
        guard covered >= 20 else { return nil }
        return Self.recentWindow / covered * unitMetres
    }

    /// The ground covered by `date` and the seconds it took, up to the last
    /// distance that arrived: what averages read, so they hold still between
    /// bursts. Samples arrive in time order, so this is a binary search.
    public func moved(by date: Date) -> (metres: Double, seconds: Double) {
        let now = seconds(at: date)
        var low = 0
        var high = samples.count
        while low < high {
            let middle = (low + high) / 2
            if samples[middle].end <= now { low = middle + 1 } else { high = middle }
        }
        guard low > 0 else { return (0, 0) }
        return (covered[low - 1], samples[low - 1].end)
    }

    /// Seconds into the mile (or km) you're on.
    public func splitSeconds(at date: Date) -> Double { max(0, seconds(at: date) - splitStartedAt) }

    /// Whole miles (or km) done.
    public var wholeSplits: Int { unitMetres > 0 ? Int(metres / unitMetres) : 0 }

    /// How far into the mile (or km) you're on, 0 to 1.
    public var splitProgress: Double {
        guard unitMetres > 0 else { return 0 }
        return metres.truncatingRemainder(dividingBy: unitMetres) / unitMetres
    }
}
