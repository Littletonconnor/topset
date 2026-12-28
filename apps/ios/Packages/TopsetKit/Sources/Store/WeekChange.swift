import Contracts
import Foundation
import Training

/// The one question a finished week asks the lifter beyond the coach's own fix. A week asks at most one, the
/// next weeks' weights first; the others wait for a later week.
public enum WeekChange: Hashable, Sendable {
    /// Maxes ready to step up after the weeks they held for.
    case maxes(MaxSteps)
    /// A lighter week after two lifts stalled.
    case lighter(EarlyDeload)
    /// Six weeks of extra sets are over.
    case evenSets(BringUpEnd)
    /// The number of sets a muscle did best on.
    case ownSets(OwnSetsFind)
    /// Which way body weight should go.
    case weight(WeightAsk)

    /// It changes the program; a weight goal doesn't.
    var isTraining: Bool {
        if case .weight = self { false } else { true }
    }

    /// Its name in the logs.
    var kind: String {
        switch self {
        case .maxes: "maxes"
        case .lighter: "lighterWeek"
        case .evenSets: "evenSets"
        case .ownSets: "ownSets"
        case .weight: "weight"
        }
    }

    /// A yes: what it did, and the change-log lines that undo it.
    public struct Taken: Hashable, Sendable {
        public var change: WeekChange
        public var text: String
        var entryIDs: [String]

        public var canUndo: Bool { !entryIDs.isEmpty }
    }
}

/// Six weeks of extra sets, over: what the muscle's own lift did, and the program with its sets put back.
public struct BringUpEnd: Hashable, Sendable {
    public var run: BringUpRun
    public var even: ProgramSpec
    /// The first muscle's lift from its best set at the start to now; nil without sets on both ends.
    public var lift: BringUpResult.Lift?
}
