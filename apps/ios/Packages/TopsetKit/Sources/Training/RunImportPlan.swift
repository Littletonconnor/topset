// Which runs from Apple Health to bring in, when the same outing can come
// from two apps at different times: the richer recording is the one kept.

import Foundation

/// One recording of a run, as the import compares them.
public struct RunRecording: Sendable, Equatable {
    public var start: Date
    public var metres: Double
    public var seconds: Double
    /// A run, walk or hike; false for rides, classes, machines and swims.
    public var isOnFoot: Bool
    /// Splits plus one for heart rate: the recording with more wins.
    public var detail: Int
    /// True for a run brought in from another app, which a richer recording
    /// of the same outing may take the place of. Runs tracked in Topset stay.
    public var replaceable: Bool
    /// Which cardio it is; nil when not compared.
    public var kind: CardioKind?
    /// The lifter's date for it, "2026-12-21".
    public var day: String
    /// True when only the day is sure: typed in afterwards or logged by the lifter's AI.
    public var isLoose: Bool

    public init(
        start: Date, metres: Double, seconds: Double = 0, isOnFoot: Bool = true, detail: Int, replaceable: Bool,
        kind: CardioKind? = nil, day: String = "", isLoose: Bool = false
    ) {
        self.start = start
        self.metres = metres
        self.seconds = seconds
        self.isOnFoot = isOnFoot
        self.detail = detail
        self.replaceable = replaceable
        self.kind = kind
        self.day = day
        self.isLoose = isLoose
    }

    /// How much of the outing it holds: its length in five-minute steps, up
    /// to 30 percent more for heart rate, a distance and splits. A long run
    /// is never swapped for a stretch of it that has heart rate.
    var worth: Int { max(1, Int((seconds / 300).rounded())) * (10 + min(detail, 3)) }

    /// True when this one should be kept over `other`.
    func beats(_ other: RunRecording) -> Bool { (worth, detail) > (other.worth, other.detail) }
}

/// What one import does: the fresh recordings to save, by index, and the
/// runs already here they take the place of.
public struct RunImportPlan: Sendable, Equatable {
    public var save: [Int] = []
    public var replace: [Int] = []
}

extension RunMatch {
    /// Richest first, then newest. Saves a fresh recording of an outing
    /// that isn't here; for one that is, saves it only when it is richer than a
    /// replaceable run here, which it replaces. At most `limit` saves.
    public static func plan(fresh: [RunRecording], here: [RunRecording], limit: Int) -> RunImportPlan {
        var plan = RunImportPlan()
        var kept = here.enumerated().map { (index: Optional($0.offset), run: $0.element) }
        let order = fresh.indices.sorted { first, second in
            let one = fresh[first]
            let two = fresh[second]
            return one.beats(two) || (!two.beats(one) && one.start > two.start)
        }
        for index in order where plan.save.count < limit {
            let run = fresh[index]
            let match = kept.firstIndex { same($0.run, run) }
            if let match {
                let old = kept[match]
                guard old.run.replaceable, run.beats(old.run), let oldIndex = old.index else { continue }
                plan.replace.append(oldIndex)
                kept[match] = (nil, run)
            } else {
                kept.append((nil, run))
            }
            plan.save.append(index)
        }
        return plan
    }
}
