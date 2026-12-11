import Store
import Testing

@testable import Proposals

@Suite("Proposal review")
struct ProposalReviewScreenTests {
    @Test("every reason a draft can't be accepted has its own sentence")
    func failures() {
        let texts = [
            ProposalReviewScreen.text(.notPending),
            ProposalReviewScreen.text(.noProgram),
            ProposalReviewScreen.text(.doesNotApply(.noSuchSlot("push-a.2"))),
        ]
        #expect(Set(texts).count == 3)
        #expect(texts.allSatisfy { $0.hasSuffix(".") && !$0.contains("kg") })
    }
}
