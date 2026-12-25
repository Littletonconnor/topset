import Contracts
import Foundation
import Training

/// Today's workout cut to the time the lifter has, as Today shows it and as
/// the workout starts. Only today changes: the program keeps its day, and
/// nothing left out is added to the next workout.
public struct ShortWorkout: Equatable, Sendable {
    /// The time picked: 25.
    public let minutes: Int
    /// The day with the lifts that stay, at the sets each keeps.
    public let day: ProgramDay
    /// The lifts left out, by name, in the day's order.
    public let leftOut: [String]

    /// - Parameter focus: the muscles the program is bringing up.
    public init(_ day: ProgramDay, minutes: Int, focus: [String] = []) {
        let sets = Self.sets(day.prescriptions, minutes: minutes, focus: focus)
        self.minutes = minutes
        leftOut = zip(day.prescriptions, sets).filter { $0.1 == 0 }.map { Catalog.name($0.0.exerciseID) }
        var short = day
        short.prescriptions = zip(day.prescriptions, sets).compactMap { $0.kept($1) }
        self.day = short
    }

    /// The times a day can be cut to, longest first; none for a day that is short already.
    public static func choices(for day: ProgramDay) -> [Int] { ShortDay.choices(lifts(day.prescriptions, focus: [])) }

    /// About how long the whole day takes, warm-up included, to the nearest 5 minutes.
    public static func wholeMinutes(_ day: ProgramDay) -> Int {
        ShortDay.wholeMinutes(lifts(day.prescriptions, focus: []))
    }

    /// "Left out today: Lat Pulldown and Barbell Curl"; nil when every lift stays.
    public var leftOutLine: String? {
        leftOut.isEmpty ? nil : String(localized: "Left out today: \(leftOut.formatted(.list(type: .and)))")
    }

    /// The sets each lift keeps, 0 for one left out.
    static func sets(_ prescriptions: [Prescription], minutes: Int, focus: [String]) -> [Int] {
        ShortDay.sets(lifts(prescriptions, focus: focus), minutes: minutes)
    }

    private static func lifts(_ prescriptions: [Prescription], focus: [String]) -> [ShortDay.Lift] {
        prescriptions.map {
            ShortDay.Lift(
                $0.exerciseID, focus: focus, sets: $0.sets,
                restSeconds: $0.restSeconds ?? Catalog.defaultRest($0.exerciseID))
        }
    }
}

extension ShortDay.Lift {
    /// A lift from the catalog, with what a short day reads of it.
    init(_ exerciseID: String, focus: [String], sets: Int, logged: Int = 0, restSeconds: Int) {
        let exercise = Catalog.exercise(exerciseID)
        self.init(
            region: exercise.flatMap {
                ShortDay.Region(movementPattern: $0.movementPattern, mechanic: $0.mechanic)
            },
            isFocus: !Set(focus).isDisjoint(with: exercise?.primaryMuscles ?? []),
            sets: sets, logged: logged, restSeconds: restSeconds)
    }
}

extension Prescription {
    /// The prescription at `sets`, or nil at none.
    func kept(_ sets: Int) -> Prescription? {
        guard sets > 0 else { return nil }
        var kept = self
        kept.sets = sets
        return kept
    }
}
