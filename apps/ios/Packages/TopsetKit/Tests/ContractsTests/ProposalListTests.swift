import Foundation
import Testing

@testable import Contracts

@Suite("Proposal list")
struct ProposalListTests {
    @Test("a list skips a draft it can't read and keeps the rest")
    func listSkipsUnreadable() throws {
        let good = try JSONSerialization.jsonObject(
            with: ProgramPlanTests.schemaFixture("Proposal/swap-incline.json"))
        var odd = try #require(good as? [String: Any])
        odd["kind"] = "a_kind_from_the_future"
        odd["id"] = "prp_01M9M929YC7NNV8DWGCRZ19M85"
        let data = try JSONSerialization.data(withJSONObject: ["proposals": [odd, good]])

        let list = try WireFormat.decoder().decode(ProposalList.self, from: data)

        #expect(list.proposals.map(\.title) == ["Swap incline dumbbells for low-incline barbell, deload week 6"])
        #expect(list.unreadable == 1)
    }
}
