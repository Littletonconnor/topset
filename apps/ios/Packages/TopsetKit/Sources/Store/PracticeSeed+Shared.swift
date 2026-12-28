import Contracts
import Foundation
import SwiftData
import Training

/// What other people, and an AI, put in front of the practice lifter.
extension PracticeSeed {
    /// Five friends, their week and the trail, and their challenges.
    func addFriends() {
        let demo = DemoFriends(now: now)
        let state = FriendsState(at: now)
        context.insert(state)
        if let tab = demo.tab { state.apply(tab, at: now) }
        if let challenges = demo.challenges { state.apply(challenges) }
        state.apply(demo.leaderboard)
        if let page = demo.rileyPage { context.insert(FriendPageState(page, at: now)) }
        save()
    }

    /// A program from the lifter's AI that passes the fit check, waiting for them to accept it.
    func addDraft(from author: String) -> String {
        var plan = DemoSeed.fitting(DemoSeed.claudeProgram)
        plan.name = "Strength"
        for day in plan.days.indices {
            for slot in plan.days[day].prescriptions.indices {
                if athlete.effort == nil { plan.days[day].prescriptions[slot].rpe = nil }
                if case .load(let lb) = plan.days[day].prescriptions[slot].target {
                    plan.days[day].prescriptions[slot].target = .load(lb: rounded(lb))
                }
            }
        }
        let record = ProposalRecord(
            id: ProposalID(), createdAt: now.addingTimeInterval(-600),
            author: Actor(kind: .ai, connectionId: "con_practice", name: author), programID: nil,
            title: plan.name, reason: DemoSeed.claudeReason,
            diff: ProposalDiff(fromVersion: nil, toVersion: nil, effectiveFromWeek: nil, items: [], unchanged: nil),
            status: .pending, expiresAt: now.addingTimeInterval(7 * 86_400), payload: .newProgram(plan))
        context.insert(Proposal(record))
        save()
        return record.id.rawValue
    }

    /// A pound load as a weight on the lifter's own plates.
    private func rounded(_ pounds: Double) -> Double {
        let unit = athlete.preferences?.units ?? .pounds
        guard unit == .kilograms else { return pounds }
        return unit.toPounds((unit.fromPounds(pounds) / 2.5).rounded() * 2.5)
    }

    private func save() {
        do {
            try context.save()
        } catch {
            Diagnostics.report(error, area: "guide.practice")
        }
    }
}
