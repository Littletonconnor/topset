import Store
import Testing

@Suite("Training limits")
struct TrainingLimitTests {
    @Test("the area is cut to 40 characters, as the schema allows")
    func length() {
        let limit = TrainingLimit(area: String(repeating: "a", count: 60), note: "No overhead pressing")
        #expect(limit.area.count == 40)
    }
}
