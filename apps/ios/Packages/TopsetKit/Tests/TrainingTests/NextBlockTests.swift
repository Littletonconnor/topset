import Testing

@testable import Training

@Suite("Next block")
struct NextBlockTests {
    struct Document: Decodable, Sendable {
        let blockReview: [ReviewCase]
    }

    struct ReviewCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: BlockReviewInput
        let expected: NextBlock

        var testDescription: String { name }
    }

    static let loaded = loadFixture("block-review", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().blockReview.count > 5)
    }

    @Test("blockReview matches block-review.json", arguments: document?.blockReview ?? [])
    func matches(_ testCase: ReviewCase) {
        #expect(NextBlock.review(testCase.input) == testCase.expected)
    }

    @Test("purpose text names the block and what it is for")
    func purposeText() {
        #expect(BlockPurpose.build.text == "Build · More sets, moderate reps")
        #expect(BlockPurpose.heavy.next(for: .strength) == .test)
    }
}
