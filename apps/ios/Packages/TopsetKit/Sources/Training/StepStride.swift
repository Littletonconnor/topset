// Treadmill distance from steps: each step times a stride that fits how fast
// the feet turn over, learned from the lifter's own outdoor runs and walks,
// where GPS measured the ground those steps covered.

import Foundation

/// Stride length against cadence, fitted by weighted least squares from
/// outdoor stretches. Saved as JSON on the phone, one for runs and one for walks.
public struct StepStride: Codable, Sendable, Equatable {
    /// A stretch of moving with good GPS: how fast the feet turned over and
    /// how far each step went.
    public struct Stretch: Sendable, Equatable {
        public var stepsPerMinute: Double
        public var metresPerStep: Double

        public init(stepsPerMinute: Double, metresPerStep: Double) {
            self.stepsPerMinute = stepsPerMinute
            self.metresPerStep = metresPerStep
        }
    }

    /// A stretch lasts at least this long, so a few steps of GPS noise can't decide it.
    public static let stretchSeconds = 30.0
    /// About five minutes outside before the fit replaces the phone's own estimate.
    public static let enoughWeight = 10.0
    /// Older stretches fade so the stride follows the lifter as they get fitter.
    static let memory = 120.0
    static let cadences = 40.0...250.0
    static let strides = 0.25...2.6

    public let walking: Bool
    private var weight = 0.0
    private var sumX = 0.0
    private var sumY = 0.0
    private var sumXX = 0.0
    private var sumXY = 0.0

    public init(walking: Bool) {
        self.walking = walking
    }

    /// Enough outdoor stretches to trust over the phone's own estimate.
    public var isLearned: Bool { weight >= Self.enoughWeight }

    /// Adds stretches; one that no person could take is left out.
    public mutating func learn(_ stretches: [Stretch], weight each: Double = 1) {
        for stretch in stretches
        where Self.cadences.contains(stretch.stepsPerMinute) && Self.strides.contains(stretch.metresPerStep) {
            let x = stretch.stepsPerMinute
            let y = stretch.metresPerStep
            weight += each
            sumX += each * x
            sumY += each * y
            sumXX += each * x * x
            sumXY += each * x * y
            fade()
        }
    }

    /// Past `memory`, every sum shrinks in step, so older stretches count for less.
    private mutating func fade() {
        guard weight > Self.memory else { return }
        let fade = Self.memory / weight
        weight *= fade
        sumX *= fade
        sumY *= fade
        sumXX *= fade
        sumXY *= fade
    }

    /// Metres per step at this cadence. Before anything is learned, a typical
    /// adult stride for the gait.
    public func metresPerStep(at stepsPerMinute: Double) -> Double {
        guard weight > 0 else { return walking ? 0.72 : 1.05 }
        let meanX = sumX / weight
        let meanY = sumY / weight
        let spread = sumXX / weight - meanX * meanX
        // Cadence that barely varied says nothing about slope: use the mean stride.
        guard spread >= 16 else { return Self.clamp(meanY) }
        let slope = (sumXY / weight - meanX * meanY) / spread
        // Read the line only a little past the cadences it was learned on.
        let x = min(max(stepsPerMinute, meanX - 2 * spread.squareRoot()), meanX + 2 * spread.squareRoot())
        return Self.clamp(meanY + slope * (x - meanX))
    }

    /// The ground `steps` covered in `seconds`: the learned stride, or the
    /// phone's own distance until there is one.
    public func metres(steps: Int, seconds: Double, phoneMetres: Double?) -> Double {
        guard steps > 0, seconds > 0 else { return 0 }
        if !isLearned, let phoneMetres { return phoneMetres }
        return Double(steps) * metresPerStep(at: Double(steps) / seconds * 60)
    }

    private static func clamp(_ stride: Double) -> Double {
        min(max(stride, strides.lowerBound), strides.upperBound)
    }
}
