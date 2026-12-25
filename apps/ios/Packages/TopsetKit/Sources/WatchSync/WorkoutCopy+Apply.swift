import Foundation
import Training

extension WorkoutCopy {
    /// The copy after a command, by the rules the phone follows, so the
    /// Watch shows at once what the phone will say.
    public mutating func apply(_ command: WatchCommand) {
        guard command.workoutID == id else { return }
        switch command.action {
        case .set(let result): take(result)
        case .addSet(let liftID, let setID): addSet(to: liftID, id: setID)
        case .skip(let liftID): skip(liftID)
        case .rest(let endsAt, let seconds):
            restEndsAt = endsAt
            if endsAt != nil { restSeconds = seconds }
        case .finish, .recording, .saved, .trouble: break
        }
    }

    private mutating func take(_ result: WatchCommand.Result) {
        guard let block = blocks.firstIndex(where: { $0.contains { $0.id == result.setID } }),
            let index = blocks[block].firstIndex(where: { $0.id == result.setID })
        else { return }
        let wasLogged = blocks[block][index].isLogged
        blocks[block][index].figure = result.figure
        blocks[block][index].loggedAt = result.loggedAt
        guard wasLogged != (result.loggedAt != nil) else { return }
        // A lift's last set starts no rest: another lift follows.
        let seconds = Self.firstToDo(in: blocks[block]) == nil ? 0 : blocks[block][index].restSeconds
        guard let at = result.loggedAt, seconds > 0 else {
            restEndsAt = nil
            return
        }
        restEndsAt = at.addingTimeInterval(TimeInterval(seconds))
        restSeconds = seconds
    }

    /// One more set like the lift's last, at the end of its block.
    private mutating func addSet(to liftID: String, id: String) {
        guard row(id) == nil, let block = blocks.firstIndex(where: { $0.contains { $0.liftID == liftID } }),
            var copy = blocks[block].last(where: { $0.liftID == liftID && $0.figure.type.isWork })
        else { return }
        copy.id = id
        copy.loggedAt = nil
        copy.figure.rpe = nil
        blocks[block].append(copy)
    }

    private mutating func skip(_ liftID: String) {
        for block in blocks.indices { blocks[block].removeAll { $0.liftID == liftID && !$0.isLogged } }
        blocks.removeAll(where: \.isEmpty)
        let left = Set(rows.map(\.liftID))
        lifts.removeAll { !left.contains($0.id) }
    }
}
