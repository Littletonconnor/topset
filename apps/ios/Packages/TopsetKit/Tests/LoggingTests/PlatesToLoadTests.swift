import Testing
import Training

@testable import Logging

@Suite("Plates to load")
struct PlatesToLoadTests {
    private let gym = GymInput.standard

    private func load(_ loadLb: Double, after onBarLb: Double? = nil) -> PlatesToLoad? {
        PlatesToLoad(loadLb: loadLb, onBarLb: onBarLb, gym: gym)
    }

    @Test("a first set gets everything that goes on each side")
    func first() {
        #expect(load(190)?.platesLb == [45, 25, 2.5])
        #expect(load(190)?.title == "Each side")
        #expect(load(45)?.title == "Just the bar")
    }

    @Test("a heavier set names only the plates to add")
    func add() {
        #expect(load(190, after: 135)?.move == .add)
        #expect(load(190, after: 135)?.platesLb == [25, 2.5])
        #expect(load(225, after: 135)?.platesLb == [45])
    }

    @Test("a lighter set names the plates to take off, and the bare bar in words")
    func takeOff() {
        #expect(load(135, after: 190)?.title == "Take off each side")
        #expect(load(135, after: 190)?.platesLb == [25, 2.5])
        #expect(load(45, after: 135)?.title == "Just the bar")
    }

    @Test("when plates come off and go on, the whole side is named")
    func swap() {
        #expect(load(195, after: 190)?.move == .all)
        #expect(load(195, after: 190)?.platesLb == [45, 25, 5])
    }

    @Test("the same weight again says nothing, and neither does one this gym can't make")
    func nothing() {
        #expect(load(190, after: 190) == nil)
        #expect(load(191) == nil)
    }
}
