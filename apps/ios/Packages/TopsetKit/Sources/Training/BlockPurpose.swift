// Blocks with a purpose, ported from packages/training/src/blockPurpose.ts:
// the lifter's goal picks the next block from the one that just ended. Muscle
// goals build every block; strength goals go build, heavy, test; "both"
// alternates build and heavy. Main lifts take the block's reps and effort.

public enum BlockPurpose: String, Codable, Hashable, Sendable, CaseIterable {
    case build, heavy, test

    /// A test block is one week: a top set on each main lift, then the next build.
    public static let testWeeks = 1

    /// "Build".
    public var name: String {
        switch self {
        case .build: "Build"
        case .heavy: "Heavy"
        case .test: "Test"
        }
    }

    /// "Build · More sets, moderate reps".
    public var text: String {
        switch self {
        case .build: "\(name) · More sets, moderate reps"
        case .heavy: "\(name) · Fewer reps, heavier loads"
        case .test: "\(name) · A top set to RPE 9 on each main lift"
        }
    }

    /// Why a main lift takes the block's reps, for the change's reason.
    public var why: String {
        switch self {
        case .build: "to add muscle"
        case .heavy: "to build top-end strength"
        case .test: "to measure your strength"
        }
    }

    /// The rep range and effort a main lift takes in this kind of block.
    public var plan: (reps: Bounds, rpe: Bounds) {
        switch self {
        case .build: (Bounds(min: 8, max: 12), Bounds(min: 7, max: 8))
        case .heavy: (Bounds(min: 3, max: 6), Bounds(min: 8, max: 9))
        case .test: (Bounds(min: 1, max: 5), Bounds(min: 9, max: 9))
        }
    }

    /// The block after this one for a goal.
    public func next(for goal: TrainingGoal) -> BlockPurpose {
        switch (goal, self) {
        case (.muscle, _): .build
        case (.strength, .build): .heavy
        case (.strength, .heavy): .test
        case (.both, .build): .heavy
        default: .build
        }
    }
}

/// What the lifter's blocks aim at.
public enum TrainingGoal: String, Codable, Hashable, Sendable {
    case muscle, strength, both
}
