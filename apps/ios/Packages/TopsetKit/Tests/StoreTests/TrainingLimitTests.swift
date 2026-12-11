import Store
import Testing

@Suite("Training limits")
struct TrainingLimitTests {
    @Test("a typed line splits into where and what to avoid")
    func split() throws {
        let limit = try #require(TrainingLimit.parse("  Left shoulder, no overhead pressing "))
        #expect(limit.area == "Left shoulder")
        #expect(limit.note == "No overhead pressing")
        let dash = try #require(TrainingLimit.parse("Lower back – no heavy deadlifts"))
        #expect(dash.area == "Lower back")
    }

    @Test("a line without a separator is both, and a blank line is nothing")
    func whole() throws {
        let limit = try #require(TrainingLimit.parse("Bad knees"))
        #expect(limit.area == "Bad knees" && limit.note == "Bad knees")
        #expect(TrainingLimit.parse("   ") == nil)
        #expect(TrainingLimit.parse("Knees,")?.note == "Knees,")
    }

    @Test("the area is cut to 40 characters, as the schema allows")
    func length() throws {
        let limit = try #require(TrainingLimit.parse(String(repeating: "a", count: 60)))
        #expect(limit.area.count == 40)
    }
}
