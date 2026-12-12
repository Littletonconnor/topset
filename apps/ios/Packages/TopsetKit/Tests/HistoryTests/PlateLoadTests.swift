import Testing

@testable import History

@Suite("Plate load")
struct PlateLoadTests {
    @Test("loads round down to a buildable 5 lb and fill heaviest plates first")
    func plates() {
        let load = PlateLoad(292)
        #expect(load.loadLb == 290)
        #expect(load.perSide == [45, 45, 25, 5, 2.5])
        #expect(load.text == "45 + 45 + 25 + 5 + 2.5 a side")
        #expect(load.spoken == "two 45s, a 25, a 5 and a 2.5 a side")
    }

    @Test("plate milestones load as whole plates")
    func milestones() {
        #expect(PlateLoad(315).perSide == [45, 45, 45])
        #expect(PlateLoad(135).perSide == [45])
        #expect(PlateLoad(225).spoken == "two 45s a side")
    }

    @Test("under the bar's weight it's just the bar")
    func bar() {
        #expect(PlateLoad(30).loadLb == 45)
        #expect(PlateLoad(30).perSide.isEmpty)
        #expect(PlateLoad(30).text == "Just the bar")
    }
}
