import Testing

@testable import DesignSystem

@Suite("The small plates along a trail")
struct TrailWayTests {
    @Test("one at every milestone passed, none past the furthest")
    func every() {
        #expect(TrailWay(every: 5).plates(upTo: 17) == [5, 10, 15])
        #expect(TrailWay(every: 5).plates(upTo: 4).isEmpty)
        #expect(TrailWay().plates(upTo: 100).isEmpty)
    }

    @Test("a long trail keeps its plates apart, wherever everyone is on it")
    func apart() {
        let way = TrailWay(every: 5, most: 100)
        #expect(way.plates(upTo: 100).count <= 8)
        #expect(way.plates(upTo: 40).allSatisfy(way.plates(upTo: 100).contains))
    }
}
