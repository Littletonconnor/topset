import Testing

@testable import DesignSystem

@MainActor
@Suite("The lifter's own week as a bar")
struct WeekLoadBarTests {
    @Test("a plan fills the bar, extra days never overflow it, and without a plan there is always room")
    func room() {
        #expect(WeekLoadBar.room(done: 2, planned: 4) == 4)
        #expect(WeekLoadBar.room(done: 5, planned: 4) == 5)
        #expect(WeekLoadBar.room(done: 1, planned: nil) == 4)
        #expect(WeekLoadBar.room(done: 6, planned: nil) == 7)
    }
}
