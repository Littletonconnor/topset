import Foundation
import Training

/// What a lifter can share as a picture: a finished workout, or one new best
/// from it. The words are already written, so the picture only lays them out,
/// and every weight has a form without it for a lifter who keeps loads private.
public enum ShareMoment: Hashable, Sendable, Identifiable {
    case workout(SharedWorkout)
    case best(SharedBest)

    public var id: Self { self }
}

/// A finished workout to share: its name, one line of figures, then every lift.
public struct SharedWorkout: Hashable, Sendable {
    /// One lift and its top set.
    public struct Line: Hashable, Sendable {
        /// The lift whose drawing the row shows.
        public var exerciseID: String
        /// "Back Squat".
        public var name: String
        /// Its top set, read by people who don't lift: "245 lb × 6".
        public var figure: String
        /// The same with no load in it: "4 sets".
        public var figureWithoutWeights: String
        /// A new best in the workout, tagged PR.
        public var isBest: Bool
        /// How many sets counted.
        public var sets: Int

        public init(
            exerciseID: String, name: String, figure: String, figureWithoutWeights: String,
            isBest: Bool = false, sets: Int = 0
        ) {
            self.exerciseID = exerciseID
            self.name = name
            self.figure = figure
            self.figureWithoutWeights = figureWithoutWeights
            self.isBest = isBest
            self.sets = sets
        }
    }

    /// "Lower A".
    public var name: String
    /// "48 min · 18 sets · 1 PR".
    public var detail: String
    /// Every lift, in the order it was done.
    public var lines: [Line]
    /// "18 sets, 1 PR", for a link.
    public var tally: String
    /// The workout it is, for a link to it; nil for one that can't be linked to.
    public var workoutID: String?

    public init(
        name: String, detail: String, lines: [Line], tally: String = "", workoutID: String? = nil
    ) {
        self.tally = tally
        self.workoutID = workoutID
        self.name = name
        self.detail = detail
        self.lines = lines
    }
}

/// One new best to share: the lift and the set that did it, as one big number
/// over a short line.
public struct SharedBest: Hashable, Sendable {
    /// The big number and what it counts: "245" over "lb × 6".
    public struct Figure: Hashable, Sendable {
        public var number: String
        public var measure: String

        public init(number: String, measure: String) {
            self.number = number
            self.measure = measure
        }
    }

    public var exerciseID: String
    /// "Back Squat".
    public var name: String
    public var figure: Figure
    /// The same with no load in it: "6" over "reps".
    public var figureWithoutWeights: Figure
    /// What was on the bar, for the picture of it.
    public var loadLb: Double?
    /// The workout it was done in, for a link to it.
    public var workoutID: String?

    /// - Parameters:
    ///   - set: the set the best came from.
    ///   - workoutID: the workout it was done in.
    public init(
        exerciseID: String, name: String, set: SetInput, workoutID: String? = nil, unit: WeightUnit = .current
    ) {
        self.workoutID = workoutID
        loadLb = set.loadLb
        self.exerciseID = exerciseID
        self.name = name
        let reps = set.reps.map(String.init) ?? "–"
        figureWithoutWeights = Figure(number: reps, measure: set.reps == 1 ? "rep" : "reps")
        let columns =
            Catalog.exercise(exerciseID)?.columns(of: [set]) ?? SetColumns(tracking: .weightReps, loadMode: .weight)
        let load = columns.weightText(of: set, unit: unit)
        figure = load.map { Figure(number: $0, measure: "\(unit.symbol) × \(reps)") } ?? figureWithoutWeights
    }
}
