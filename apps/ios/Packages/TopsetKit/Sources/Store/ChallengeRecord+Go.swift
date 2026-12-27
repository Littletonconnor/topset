import Contracts
import Foundation

/// Goes the phone counts before the server has, so a set of push-ups moves the board as it is added.
extension ChallengeRecord {
    /// Counts one of the lifter's goes as the server will: push-ups add up, the
    /// longest hang stays and so does the fastest deck.
    mutating func count(_ go: ChallengeGo) {
        let was = members.first(where: \.me)?.score
        let amount = Double(go.amount)
        switch go.kind {
        case .add: setMyScore((was ?? 0) + amount)
        case .hang: setMyScore(max(was ?? 0, amount))
        case .deck: setMyScore(min(was ?? .infinity, amount))
        case .undo: break
        }
    }

    mutating func setMyScore(_ score: Double?) {
        guard let mine = members.firstIndex(where: \.me) else { return }
        members[mine].score = score
    }
}

extension ChallengesRecord {
    /// Counts goes the server hasn't had yet, leaving out any taken back since.
    mutating func count(_ waiting: [(challengeID: String, go: ChallengeGo)]) {
        let undone = Set(waiting.filter { $0.go.kind == .undo }.map { "\($0.challengeID):\($0.go.at)" })
        for (id, go) in waiting where !undone.contains("\(id):\(go.at)") {
            guard let place = running.firstIndex(where: { $0.id == id }) else { continue }
            running[place].count(go)
        }
    }
}
