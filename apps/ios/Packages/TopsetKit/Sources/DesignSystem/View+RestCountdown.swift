import SwiftUI

extension View {
    /// The countdown in the big rest timer's ring, read from the floor between
    /// sets. Fixed, like the ring it fills: it is far past the largest text already.
    public func restCountdown() -> some View {
        font(.system(size: 72, weight: .bold)).monospacedDigit().tracking(-1.5)
    }
}
