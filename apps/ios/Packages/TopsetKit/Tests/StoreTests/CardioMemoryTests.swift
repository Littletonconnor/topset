import Foundation
import Testing
import Training

@testable import Store

@Suite("Remembering kinds of cardio")
struct CardioMemoryTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "CardioMemoryTests.\(UUID().uuidString)"))
    }

    @Test("a new lifter has the first four and none outlined")
    func fresh() {
        #expect(CardioMemory(defaults).choices == CardioChoices())
        #expect(CardioMemory(defaults).choices.last == nil)
    }

    @Test("a kind done stays among the four after a relaunch")
    func kept() {
        CardioMemory(defaults).choose(.spinClass)
        let later = CardioMemory(defaults).choices
        #expect(later.last == .spinClass)
        #expect(later.tiles.contains(.spinClass))
    }

    @Test("the last run or walk from before all cardio keeps its outline")
    func migrated() {
        defaults.set(true, forKey: CardioMemory.oldWalking)
        defaults.set(true, forKey: CardioMemory.oldTreadmill)
        #expect(CardioMemory(defaults).choices.last == .treadmillWalk)
        CardioMemory(defaults).choose(.rower)
        #expect(CardioMemory(defaults).choices.recent == [.rower, .treadmillWalk])
    }
}
