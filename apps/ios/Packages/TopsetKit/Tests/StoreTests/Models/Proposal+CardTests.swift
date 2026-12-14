import Contracts
import Foundation
import Testing

@testable import Store

@Suite("A draft's card")
struct ProposalCardTests {
    @Test("the meta line names weeks and days, singular for one")
    func meta() {
        #expect(Proposal.meta(weeks: 8, days: 5) == "8 weeks · 5 days a week")
        #expect(Proposal.meta(weeks: 1, days: 1) == "1 week · 1 day a week")
    }
}
