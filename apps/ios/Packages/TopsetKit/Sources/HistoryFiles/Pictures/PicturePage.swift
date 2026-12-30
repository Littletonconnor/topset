import Foundation

/// One picture as it is read from the top: sets go to the nearest lift's name
/// above them, and a day starts a workout.
struct PicturePage {
    let isLift: (String) -> Bool

    private var done: [PictureLog.Workout] = []
    private var current = PictureLog.Workout(name: nil, day: nil, lifts: [])
    /// Lines since the last set that could be the next lift's name.
    private var names: [String] = []

    init(isLift: @escaping (String) -> Bool) {
        self.isLift = isLift
    }

    var workouts: [PictureLog.Workout] { current.lifts.isEmpty ? done : done + [current] }

    mutating func add(day: Date) {
        if !current.lifts.isEmpty {
            done.append(current)
            current = PictureLog.Workout(name: nil, day: nil, lifts: [])
        }
        // The first day stands: a second one above the sets is a time or a streak.
        if current.day == nil { current.day = day }
    }

    mutating func add(line: String) {
        if Self.couldBeName(line) { names.append(line) }
    }

    /// Sets under the name written with them, or else the last line above that is a lift.
    mutating func add(_ sets: [PictureLog.LoggedSet], under written: String) {
        let name = written.isEmpty ? names.last(where: isLiftName) ?? names.last ?? "" : written
        if current.lifts.isEmpty, current.name == nil {
            // A title stands above the lift; a line between it and its sets is a note.
            current.name = names.prefix { $0 != name }.first { !isLiftName($0) }.map { String($0.prefix(80)) }
        }
        names = []
        if name.isEmpty || current.lifts.last?.name == name {
            // At the top of a picture that starts mid-lift they have no name: the lift of the picture before is theirs.
            if current.lifts.isEmpty { current.lifts.append(PictureLog.Lift(name: "", sets: [])) }
            current.lifts[current.lifts.count - 1].sets += sets
        } else {
            current.lifts.append(PictureLog.Lift(name: String(name.prefix(80)), sets: sets))
        }
    }

    /// "Push" and "Leg day" name a day of a split, however much one looks like a lift Topset knows ("Push Up").
    private func isLiftName(_ line: String) -> Bool {
        let words = line.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        return isLift(line) && !words.allSatisfy(Self.splitWords.contains)
    }

    private static let splitWords: Set<String> = [
        "push", "pull", "leg", "legs", "upper", "lower", "full", "body", "chest", "back", "shoulders", "arms", "core",
        "day", "and", "a", "b", "c", "d", "1", "2", "3", "4", "5", "6", "7",
    ]

    /// Words an app puts around the sets, which name no lift.
    private static let labels: Set<String> = [
        "set", "sets", "reps", "rep", "weight", "volume", "duration", "notes", "note", "add set", "add exercise",
        "barbell", "dumbbell", "machine", "cable", "bodyweight", "superset", "edit", "share", "done", "back", "finish",
        "history", "home", "profile", "workout", "workouts", "exercises",
        "previous", "records", "best set", "today", "cancel", "save", "prs", "warm-up", "warm up", "working sets",
        "summary", "details", "log set", "complete", "completed",
    ]

    static func couldBeName(_ text: String) -> Bool {
        let plain = text.trimmingCharacters(in: .whitespaces).lowercased()
        guard plain.count(where: \.isLetter) >= 3, !labels.contains(plain) else { return false }
        // A clock, a length, a volume or a rest timer.
        return !plain.contains(
            #/^\d{1,2}:\d{2}|\brest\b|\d\s*(?:h|m|min|mins|sec|s|lbs?|kgs?|sets?|prs?|kcal|cal|bpm)\b/#)
    }
}
