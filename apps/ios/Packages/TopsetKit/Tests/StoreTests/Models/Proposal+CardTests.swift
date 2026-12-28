import Contracts
import Foundation
import Testing

@testable import Store

@MainActor
@Suite("A draft's card")
struct ProposalCardTests {
    static func record(title: String, weeks: Int = 8) -> ProposalRecord {
        var spec = ProgramBookTests.plan
        spec.weeks = weeks
        return ProposalRecord(
            id: ProposalID(), createdAt: .now, author: Actor(kind: .ai, connectionId: "con_x", name: "Claude"),
            programID: nil, title: title, reason: "Eight weeks of strength.",
            diff: ProposalDiff(fromVersion: nil, toVersion: 1, effectiveFromWeek: 1, items: [], unchanged: nil),
            status: .pending, expiresAt: .distantFuture, payload: .newProgram(spec))
    }

    @Test("the meta line names weeks and days, singular for one")
    func meta() {
        #expect(Proposal.meta(weeks: 8, days: 5) == "8 weeks · 5 days a week")
        #expect(Proposal.meta(weeks: 1, days: 1) == "1 week · 1 day a week")
    }

    @Test("a new program's card drops the old \", N weeks\" title suffix and keeps any other title")
    func title() {
        let spec = ProgramBookTests.plan
        let old = Proposal(Self.record(title: "\(spec.name), 8 weeks"))
        #expect(old.cardTitle == spec.name)
        #expect(old.cardMeta == Proposal.meta(weeks: 8, days: spec.days.count))
        #expect(old.cardLift == spec.leadLift)
        #expect(Proposal(Self.record(title: "Strength block 2")).cardTitle == "Strength block 2")
    }

    @Test("a program of several phases says the weeks of all of them")
    func phases() {
        let facts = Proposal.facts(title: "Winter Strength", payload: .newProgram(ProgramBookTests.phased))
        #expect(facts.meta == "5 weeks · 3 phases")
    }

    @Test("a card reads its draft once, then well under a frame per draw")
    func fast() throws {
        let draft = Proposal(Self.record(title: "Strength block 2"))
        _ = draft.cardTitle
        let runs = 200
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in
            clock.measure { for _ in 0..<runs { _ = (draft.cardTitle, draft.cardMeta) } } / runs
        }
        // The main-thread budget per change is 8 ms; one card's draw keeps a wide margin.
        #expect(try #require(times.min()) < .microseconds(200))
    }
}
