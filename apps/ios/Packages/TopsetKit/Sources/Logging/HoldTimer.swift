import Foundation

/// The hold timer in a set row: tap the check on a plank and a 3-2-1
/// lead-in runs in the time cell, then the cell counts up, filling toward
/// the planned time; a tap on the stop square logs what was held.
struct HoldTimer: Codable, Equatable {
    /// Seconds of lead-in before the hold counts, to get into position.
    static let leadIn: TimeInterval = 3
    /// The longest a hold is taken as real when the workout opens again on it.
    static let longest: TimeInterval = 10 * 60

    /// The set being held (its id).
    let setID: String
    /// When the hold starts counting: the tap plus the lead-in.
    let startsAt: Date
    /// The planned seconds, which the cell fills toward; nil fills nothing.
    let targetS: Double?

    init(setID: String, tappedAt: Date, targetS: Double?) {
        self.setID = setID
        startsAt = tappedAt.addingTimeInterval(Self.leadIn)
        self.targetS = targetS
    }

    /// One that counts from `startsAt` on, as a HIIT workout's does when the rest before it was the lead-in.
    init(setID: String, startsAt: Date, targetS: Double?) {
        self.setID = setID
        self.startsAt = startsAt
        self.targetS = targetS
    }

    /// 3, 2, 1 during the lead-in; nil once the hold counts.
    func countdown(at date: Date) -> Int? {
        let left = startsAt.timeIntervalSince(date)
        return left > 0 ? Int(left.rounded(.up)) : nil
    }

    /// Whole seconds held so far.
    func held(at date: Date) -> Double {
        max(0, date.timeIntervalSince(startsAt)).rounded(.down)
    }

    /// How full the cell is, 0 to 1, toward the planned time.
    func progress(at date: Date) -> Double {
        guard let targetS, targetS > 0 else { return 0 }
        return min(1, held(at: date) / targetS)
    }

    /// When the planned time is reached, for the tap that says so.
    var reachesTargetAt: Date? {
        targetS.map { startsAt.addingTimeInterval($0) }
    }
}
