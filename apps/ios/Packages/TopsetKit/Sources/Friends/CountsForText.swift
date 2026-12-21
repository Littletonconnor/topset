import Contracts
import Foundation

/// What Workout complete says about the running challenges a workout fed:
/// one row per challenge that counts training days, at most two, soonest
/// ending first. Read from the phone's copy of the challenges, so a day the
/// server hasn't counted yet is added here and marked "so far"; points stay
/// with the server.
enum CountsForText {
    struct Row: Equatable, Identifiable {
        let id: String
        let title: String
        let detail: String
    }

    /// The most rows the card shows, so the summary stays a glance.
    static let limit = 2

    /// The rows for a workout finished on `today` ("2026-12-18").
    static func rows(_ challenges: ChallengesRecord, today: String) -> [Row] {
        challenges.running
            .filter { counts($0.kind) && $0.startsOn <= today && today <= $0.endsOn }
            .prefix(limit)
            .compactMap { row($0, today: today) }
    }

    /// Kinds scored on days trained; a lift duel and the miles kinds count other things.
    private static func counts(_ kind: ChallengeKind) -> Bool {
        kind == .week || kind == .both || kind == .league || kind == .goal
    }

    private static func row(_ challenge: ChallengeRecord, today: String) -> Row? {
        guard let me = challenge.members.first(where: \.me), let planned = me.planned else { return nil }
        let added = me.days.map { !$0.contains(today) } ?? false
        let trained = min((me.trained ?? 0) + (added ? 1 : 0), planned)
        let title = ChallengeRowText.title(challenge)
        switch challenge.kind {
        case .week, .both:
            guard let them = challenge.members.first(where: { !$0.me && $0.state == .joined }),
                let theirs = them.planned
            else { return Row(id: challenge.id, title: title, detail: "You \(trained) of \(planned) so far") }
            let name = FriendsText.firstName(them.displayName)
            return Row(
                id: challenge.id, title: title,
                detail: "You \(trained) of \(planned), \(name) \(them.trained ?? 0) of \(theirs) so far")
        case .goal:
            let joined = challenge.members.filter { $0.state == .joined }
            let total = joined.reduce(0) { $0 + ($1.trained ?? 0) } + (added ? 1 : 0)
            let target = joined.reduce(0) { $0 + ($1.planned ?? 0) }
            let yours = added ? " · you added 1" : ""
            return Row(id: challenge.id, title: title, detail: "\(total) of \(target) days together\(yours)")
        default:
            return Row(id: challenge.id, title: title, detail: "You \(trained) of \(planned) days so far")
        }
    }
}
