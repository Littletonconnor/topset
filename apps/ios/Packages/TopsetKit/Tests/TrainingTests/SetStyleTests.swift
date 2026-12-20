import Testing

@testable import Training

@Suite("Set styles")
struct SetStyleTests {
    @Test("each style's text matches the TypeScript fixture")
    func styleText() throws {
        let doc = try rawFixture("set-style")
        #expect(!doc["style_text"].items.isEmpty)
        for testCase in doc["style_text"].items {
            let input: SetStyle.Input = try testCase["input"].decode()
            try expectMatch(SetStyle(input)?.text, testCase["expected"], testCase["name"].text)
        }
    }

    @Test("sets with minis and drops read as the TypeScript fixture does")
    func parts() throws {
        let doc = try rawFixture("set-style")
        #expect(!doc["parts"].items.isEmpty)
        for testCase in doc["parts"].items {
            let sets: [SetInput] = try testCase["sets"].decode()
            try expectMatch(SetStyle.partsLine(sets, unit: .pounds), testCase["expected"], testCase["name"].text)
        }
    }

    @Test("the next part is due as the TypeScript fixture says")
    func another() throws {
        let doc = try rawFixture("set-style")
        for testCase in doc["another"].items {
            let input: SetStyle.Input = try testCase["input"].decode()
            let reps: [Int] = try testCase["part_reps"].decode()
            let style = try #require(SetStyle(input))
            try expectMatch(style.wantsAnotherPart(reps), testCase["expected"], testCase["name"].text)
        }
    }
}
