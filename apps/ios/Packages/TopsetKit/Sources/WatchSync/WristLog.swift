import Contracts
import Foundation
import Training

/// Everything the Watch keeps: the phone's last word, and what the lifter has
/// done since that the phone hasn't said it has. Saved after every change, so
/// a workout goes on with the phone out of range or the Watch app closed.
public struct WristLog: Codable, Hashable, Sendable {
    /// What the Watch says once a workout is over.
    public struct Summary: Codable, Hashable, Sendable {
        public var workoutID: String
        public var name: String
        public var seconds: Double
        public var sets: Int
        public var bests: [String]
    }

    /// Which Watch this is, made up on first launch.
    public let watch: String
    public private(set) var phone: PhoneState?
    /// Oldest first.
    public private(set) var pending: [WatchCommand] = []
    /// The workout with the pending commands on it; nil when none runs.
    public private(set) var workout: WorkoutCopy?
    /// The workout just finished, until the lifter closes it.
    public private(set) var summary: Summary?
    private var lastNumber = 0

    public init(watch: String = UUID().uuidString) {
        self.watch = watch
    }

    /// What to send: everything the phone hasn't said it has.
    public var batch: WatchBatch { WatchBatch(watch: watch, commands: pending) }

    /// Takes the phone's word. An older one than the last, delivered late, changes nothing.
    public mutating func take(_ state: PhoneState, now: Date = .now) {
        if let phone, state.sentAt < phone.sentAt { return }
        phone = state
        let received = state.received[watch] ?? 0
        pending.removeAll { $0.number <= received }
        lastNumber = max(lastNumber, received)
        let before = workout
        rebuild()
        if let before, before.id != workout?.id, state.finished?.workoutID == before.id { close(before, at: now) }
        if let finished = state.finished, finished.workoutID == summary?.workoutID { summary?.bests = finished.bests }
        if workout != nil { summary = nil }
    }

    /// Notes something for the phone, about the workout running unless one is named.
    public mutating func add(_ action: WatchCommand.Action, workoutID: String? = nil, now: Date = .now) {
        guard let id = workoutID ?? workout?.id else { return }
        lastNumber += 1
        let command = WatchCommand(number: lastNumber, workoutID: id, madeAt: now, action: action)
        pending.append(command)
        workout?.apply(command)
    }

    /// Closes the summary.
    public mutating func clearSummary() { summary = nil }

    /// The phone's copy with the pending commands on it. One the Watch has
    /// finished stays gone, though the phone hasn't heard yet.
    private mutating func rebuild() {
        guard var copy = phone?.workout,
            !pending.contains(where: { $0.workoutID == copy.id && $0.action == .finish })
        else {
            workout = nil
            return
        }
        for command in pending { copy.apply(command) }
        workout = copy
    }

    private mutating func close(_ copy: WorkoutCopy, at date: Date) {
        workout = nil
        // With no working set the phone keeps nothing, so there is nothing to sum up.
        guard copy.hasWorkingSet else { return }
        summary = Summary(
            workoutID: copy.id, name: copy.name, seconds: max(0, date.timeIntervalSince(copy.startedAt)),
            sets: copy.rows.count { $0.isLogged && $0.figure.type.isWork }, bests: [])
    }
}

/// What the lifter does on the Watch.
extension WristLog {
    /// Logs a set with these numbers. False, with nothing noted, while it misses one.
    @discardableResult
    public mutating func log(_ row: WorkoutCopy.Row, figure: SetInput, now: Date = .now) -> Bool {
        guard let lift = workout?.lift(row.liftID), !row.isLogged,
            lift.columns.isComplete(figure, needsWeight: lift.loadMode == .weight)
        else { return false }
        add(.set(result(row, figure: figure, loggedAt: now)), now: now)
        return true
    }

    /// Says how hard a logged set was.
    public mutating func rate(_ row: WorkoutCopy.Row, rpe: Double, now: Date = .now) {
        guard var figure = workout?.row(row.id)?.figure, let at = row.loggedAt else { return }
        figure.rpe = rpe
        add(.set(result(row, figure: figure, loggedAt: at)), now: now)
    }

    /// Takes the set logged last back to planned, keeping its numbers.
    public mutating func undoLast(now: Date = .now) {
        guard var row = workout?.lastLogged else { return }
        row.figure.rpe = nil
        add(.set(result(row, figure: row.figure, loggedAt: nil)), now: now)
    }

    private func result(_ row: WorkoutCopy.Row, figure: SetInput, loggedAt: Date?) -> WatchCommand.Result {
        WatchCommand.Result(
            setID: row.id, liftID: row.liftID, exerciseID: workout?.lift(row.liftID)?.exerciseID, figure: figure,
            loggedAt: loggedAt)
    }

    /// One more set of a lift.
    public mutating func addSet(to liftID: String, now: Date = .now) {
        add(.addSet(liftID: liftID, setID: SetID().rawValue), now: now)
    }

    /// Lengthens the running rest; one already over is left alone.
    public mutating func extendRest(by seconds: Int, now: Date = .now) {
        guard let workout, let ends = workout.restEndsAt, ends > now else { return }
        let moved = ends.addingTimeInterval(TimeInterval(seconds))
        add(.rest(endsAt: moved, seconds: workout.restSeconds + seconds), now: now)
    }

    public mutating func endRest(now: Date = .now) {
        guard workout?.restEndsAt != nil else { return }
        add(.rest(endsAt: nil, seconds: 0), now: now)
    }

    /// Finishes the workout: gone from the Watch at once, and from the phone when it hears.
    public mutating func finish(now: Date = .now) {
        guard let workout else { return }
        add(.finish, now: now)
        close(workout, at: now)
    }
}
