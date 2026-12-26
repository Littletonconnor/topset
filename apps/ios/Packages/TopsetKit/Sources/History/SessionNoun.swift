import Foundation
import Training

/// What one of something logged is called: a run, a ride, a class, a swim,
/// or a session of any other cardio. A lift has workouts.
nonisolated struct SessionNoun: Hashable, Sendable {
    let one: String
    let many: String
    /// "Rides", over a list of them.
    let title: String
    /// "Fastest ride".
    let fastest: String

    static let workout = SessionNoun(
        one: String(localized: "workout"), many: String(localized: "workouts"), title: String(localized: "Workouts"),
        fastest: String(localized: "Fastest workout"))
    static let run = SessionNoun(
        one: String(localized: "run"), many: String(localized: "runs"), title: String(localized: "Runs"),
        fastest: String(localized: "Fastest run"))
    static let walk = SessionNoun(
        one: String(localized: "walk"), many: String(localized: "walks"), title: String(localized: "Walks"),
        fastest: String(localized: "Fastest walk"))
    static let ride = SessionNoun(
        one: String(localized: "ride"), many: String(localized: "rides"), title: String(localized: "Rides"),
        fastest: String(localized: "Fastest ride"))
    static let session = SessionNoun(
        one: String(localized: "session"), many: String(localized: "sessions"), title: String(localized: "Sessions"),
        fastest: String(localized: "Fastest session"))
    static let swim = SessionNoun(
        one: String(localized: "swim"), many: String(localized: "swims"), title: String(localized: "Swims"),
        fastest: String(localized: "Fastest swim"))
    static let `class` = SessionNoun(
        one: String(localized: "class"), many: String(localized: "classes"), title: String(localized: "Classes"),
        fastest: String(localized: "Fastest class"))

    private static let classes: Set = ["spin-bike", "hiit-class", "dance-class", "step-aerobics"]
    private static let swims: Set = ["swimming", "swim-intervals", "open-water-swim", "kickboard-swim"]

    /// The word for a kind of cardio.
    static func of(_ exerciseID: String) -> SessionNoun {
        if classes.contains(exerciseID) { return .class }
        if swims.contains(exerciseID) { return .swim }
        return switch CardioExercises.family(exerciseID) {
        case .run: .run
        case .walk: .walk
        case .ride: .ride
        case .other, nil: .session
        }
    }

    func word(_ number: Int) -> String { number == 1 ? one : many }

    /// "1 ride", "15 rides".
    func count(_ number: Int) -> String { "\(number) \(word(number))" }

    /// "All 15 rides", or "1 ride".
    func all(_ number: Int) -> String { number == 1 ? count(number) : String(localized: "All \(count(number))") }
}
