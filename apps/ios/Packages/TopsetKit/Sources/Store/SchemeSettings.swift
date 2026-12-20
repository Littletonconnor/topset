import Contracts
import Foundation

/// How a lift's sets are done and the settings that go with it, as a
/// program slot, a workout's lift and the Sets sheet hold them.
public struct SchemeSettings: Hashable, Sendable {
    public var scheme: Prescription.Scheme
    /// Top set + back-offs: how much lighter the back-offs are.
    public var backoffPct: Int?
    /// Rest-pause and drop sets: minis or drops after each set; nil on
    /// myo-reps, which go until one comes in short.
    public var miniSets: Int?
    /// Seconds between a set's parts.
    public var pauseSeconds: Int?
    /// Drop sets: how much lighter each drop is.
    public var dropPct: Int?

    public init(
        _ scheme: Prescription.Scheme, backoffPct: Int? = nil, miniSets: Int? = nil, pauseSeconds: Int? = nil,
        dropPct: Int? = nil
    ) {
        self.scheme = scheme
        self.backoffPct = backoffPct
        self.miniSets = miniSets
        self.pauseSeconds = pauseSeconds
        self.dropPct = dropPct
    }

    /// A program slot's.
    public init(_ prescription: Prescription) {
        self.init(
            prescription.scheme, backoffPct: prescription.backoffPct, miniSets: prescription.miniSets,
            pauseSeconds: prescription.pauseSeconds, dropPct: prescription.dropPct)
    }
}
