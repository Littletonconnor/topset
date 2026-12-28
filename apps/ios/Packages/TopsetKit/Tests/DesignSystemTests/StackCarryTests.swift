import CoreGraphics
import Foundation
import Testing

@testable import DesignSystem

@Suite("StackCarry")
struct StackCarryTests {
    @Test("a moved day's plates come from the day it left, and only they do")
    func start() {
        let move = StackCarry(from: 2, to: 5)
        #expect(move.start(of: 5) == 2)
        #expect(move.start(of: 2) == nil)
        #expect(move.start(of: 3) == nil)
    }

    @Test("two days that trade each get the other's")
    func trade() {
        let trade = StackCarry(from: 2, to: 5, isTrade: true)
        #expect(trade.start(of: 5) == 2)
        #expect(trade.start(of: 2) == 5)
    }

    @Test("a plate starts on the old pin, goes over the top and ends in its place")
    func way() {
        let start = StackCarry.away(across: -90, rise: 60, share: 0)
        let middle = StackCarry.away(across: -90, rise: 60, share: 0.5)
        let end = StackCarry.away(across: -90, rise: 60, share: 1)
        #expect(start.x == -90)
        #expect(middle.x == -45)
        #expect(middle.y == -60)
        #expect(end.x == 0)
        #expect(abs(end.y) < 0.001)
    }
}
