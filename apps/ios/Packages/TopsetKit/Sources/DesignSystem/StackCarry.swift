import CoreGraphics
import Foundation

/// A day's plates on their way to another day's pin, or two days trading.
nonisolated struct StackCarry: Equatable {
    /// Stacks, counted from 1.
    let from: Int
    let to: Int
    var isTrade = false

    /// Where a stack's plates come from; nil when they were there all along.
    func start(of week: Int) -> Int? {
        if week == to { return from }
        return isTrade && week == from ? to : nil
    }

    /// How far a plate still is from its place: up off one pin, over, and down onto the other.
    ///
    /// - Parameters:
    ///   - across: from its place back to the pin it left.
    ///   - rise: how high it goes over them.
    ///   - share: from 0 on the old pin to 1 on the new one.
    static func away(across: CGFloat, rise: CGFloat, share: Double) -> CGPoint {
        // Slow off the pin and slow onto the next.
        let gone = share * share * (3 - 2 * share)
        return CGPoint(x: across * (1 - gone), y: -rise * sin(gone * .pi))
    }
}
