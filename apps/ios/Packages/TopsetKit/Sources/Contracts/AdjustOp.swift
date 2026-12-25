/// A change to one planned session for one week only: what an AI's session
/// adjustment holds, and what the lifter's "This week only" writes. As in
/// `AdjustOp` in packages/schema/src/changes.ts.
public enum AdjustOp: Hashable, Sendable {
    /// Every planned load in the session, or one slot's, by a percent: −30 to +10.
    case scaleLoad(slotKey: String?, pct: Int)
    /// Sets added or taken away, for every slot or one: −3 to +2. Never below one set.
    case changeSets(slotKey: String?, delta: Int)
    /// One slot's working load.
    case setLoad(slotKey: String, loadLb: Double)
    /// Another exercise in the slot, with the same sets and reps.
    case swapExercise(slotKey: String, exerciseID: String)
    /// Not done that week.
    case skipExercise(slotKey: String)
    /// A rest day: the whole session is not done that week.
    case skipDay
    /// The session runs on another date that week, "2026-12-17".
    case moveDay(to: String)
    /// A lift from another day of the program joins the session that week, at
    /// these sets: what a missed day leaves behind.
    case addFromDay(dayKey: String, slotKey: String, sets: Int)

    /// The slot it touches, or nil when it touches every exercise in the session.
    public var slotKey: String? {
        switch self {
        case .scaleLoad(let slotKey, _), .changeSets(let slotKey, _): slotKey
        case .setLoad(let slotKey, _), .swapExercise(let slotKey, _), .skipExercise(let slotKey): slotKey
        case .addFromDay(_, let slotKey, _): slotKey
        case .skipDay, .moveDay: nil
        }
    }
}
