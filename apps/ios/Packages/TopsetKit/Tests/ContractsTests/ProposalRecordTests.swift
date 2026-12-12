import Foundation
import Testing

@testable import Contracts

@Suite("Proposal record")
struct ProposalRecordTests {
    @Test("decodes the schema's valid Proposal fixture")
    func decodesFixture() throws {
        let data = try ProgramPlanTests.schemaFixture("Proposal/swap-incline.json")
        let proposal = try WireFormat.decoder().decode(ProposalRecord.self, from: data)
        #expect(proposal.author.name == "Claude")
        #expect(proposal.status == .pending)
        #expect(proposal.diff.items.first?.kind == .swapped)
        #expect(proposal.diff.items.first?.location == "Push A · weeks 4–8")
        guard case .programChange(let change) = proposal.payload else {
            Issue.record("expected a program change")
            return
        }
        #expect(change.baseVersion == 4)
        #expect(change.effectiveFromWeek == 4)
        #expect(change.changes.count == 2)
        #expect(change.changes.last == .setDeload(PlanDeload(weeks: [6], setsDelta: -1, loadPct: -10)))
    }

    @Test("keeps your rejection note through a round trip, and reads without one")
    func decisionNote() throws {
        let data = try ProgramPlanTests.schemaFixture("Proposal/swap-incline.json")
        var proposal = try WireFormat.decoder().decode(ProposalRecord.self, from: data)
        #expect(proposal.decisionNote == nil)
        proposal.decisionNote = "Keep my rows"
        let again = try WireFormat.decoder().decode(ProposalRecord.self, from: WireFormat.encoder().encode(proposal))
        #expect(again.decisionNote == "Keep my rows")
    }

    @Test("round-trips")
    func roundTrips() throws {
        let data = try ProgramPlanTests.schemaFixture("Proposal/swap-incline.json")
        let proposal = try WireFormat.decoder().decode(ProposalRecord.self, from: data)
        let again = try WireFormat.decoder().decode(ProposalRecord.self, from: WireFormat.encoder().encode(proposal))
        #expect(again == proposal)
    }
}
