/// How far a picture has got from one weight to the next: what comes off
/// lifts away first, then each new plate drops on after the one before it.
nonisolated struct LoadChange: Equatable {
    /// Plates both weights share, from the first one on.
    let kept: Int
    let leaving: Int
    let coming: Int
    /// From 0 to 1, and a little past it while the spring settles.
    let progress: Double

    /// The share of the change the old plates have to get out of the way.
    private static let clearing = 0.3

    /// How far the plates coming off have gone, from 0 to 1.
    var gone: Double { leaving == 0 ? 1 : min(1, max(0, progress / Self.clearing)) }

    /// How many plates rest on it.
    var settled: Int { kept + min(Int(arrived), coming) }

    /// How far down the plate on its way is, from 0 to 1. Nil when none is.
    var falling: Double? {
        let down = arrived - Double(Int(arrived))
        return settled < kept + coming && down > 0 ? down : nil
    }

    /// How far the spring has run past the end, which the picture shows as a small give.
    var give: Double { max(0, progress - 1) }

    private var arrived: Double {
        let start = leaving == 0 ? 0 : Self.clearing
        return max(0, (progress - start) / (1 - start)) * Double(coming)
    }

    init(kept: Int, leaving: Int, coming: Int, progress: Double) {
        self.kept = kept
        self.leaving = leaving
        self.coming = coming
        self.progress = progress
    }

    /// The change from one pile of plates to another.
    init<Plate: Equatable>(from old: [Plate], to new: [Plate], progress: Double) {
        let kept = zip(old, new).prefix { $0 == $1 }.count
        self.init(kept: kept, leaving: old.count - kept, coming: new.count - kept, progress: progress)
    }

    /// How high a plate still is, from 1 at the start to 0 on the pile: slow, then faster, as anything falls.
    static func height(falling: Double) -> Double { 1 - falling * falling }
}
