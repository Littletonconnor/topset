import Foundation
import Store
import Training

/// What History's day sheet shows: every exercise done that day once, with
/// each workout's sets on its own line, and a quiet line naming the workouts.
/// Plain values, so it is tested without a database.
struct DaySummary {
    /// One workout, as the summary reads it.
    struct Entry {
        struct Exercise {
            let exerciseID: String
            let name: String
            /// Logged sets, warm-ups included, in order.
            let sets: [SetInput]
        }

        let workoutID: String
        let name: String
        let startedAt: Date
        let exercises: [Exercise]
    }

    /// One logged set, written the house way.
    struct Chip: Hashable {
        enum Kind: Hashable {
            case warmup
            case working
            /// The heaviest working set of the exercise that day.
            case top
        }

        let text: String
        let kind: Kind
    }

    /// One workout's sets of an exercise.
    struct Line: Identifiable {
        /// The workout's id.
        let id: String
        /// Shown only when the exercise was done in more than one workout that day.
        let startedAt: Date?
        let chips: [Chip]
    }

    struct Lift: Identifiable {
        /// The exercise's catalog id.
        let id: String
        let name: String
        let lines: [Line]
    }

    let lifts: [Lift]
    /// "Upper · 11 sets", "Squat, twice · 8 sets".
    let subtitle: String

    init(_ entries: [Entry]) {
        let entries = entries.sorted { $0.startedAt < $1.startedAt }
        var order: [String] = []
        var names: [String: String] = [:]
        var sets: [String: [(workout: Entry, sets: [SetInput])]] = [:]
        for entry in entries {
            for exercise in entry.exercises where !exercise.sets.isEmpty {
                if sets[exercise.exerciseID] == nil {
                    order.append(exercise.exerciseID)
                    names[exercise.exerciseID] = exercise.name
                }
                sets[exercise.exerciseID, default: []].append((entry, exercise.sets))
            }
        }
        lifts = order.map { id in
            let done = sets[id] ?? []
            let top = Self.top(done.flatMap(\.sets))
            let measured = Self.measuredColumns(id, sets: done.flatMap(\.sets))
            var marked = false
            let lines = done.map { workout, sets in
                Line(
                    id: workout.workoutID,
                    startedAt: done.count > 1 ? workout.startedAt : nil,
                    chips: sets.map { set in
                        let isTop = !marked && top == set
                        if isTop { marked = true }
                        let text = measured?.figure(of: set) ?? Self.text(set)
                        return Chip(text: text, kind: set.type == .warmup ? .warmup : isTop ? .top : .working)
                    })
            }
            return Lift(id: id, name: names[id] ?? id, lines: lines)
        }
        let working = entries.flatMap(\.exercises).flatMap(\.sets).filter { $0.type != .warmup }.count
        subtitle = [Self.names(entries.map(\.name)), working == 1 ? "1 set" : "\(working) sets"]
            .compactMap { $0 }.joined(separator: " · ")
    }

    /// Chips for a list of sets, the top set marked: the Exercise screen's day card.
    static func chips(_ sets: [SetInput], exerciseID: String) -> [Chip] {
        DaySummary([
            Entry(
                workoutID: "", name: "", startedAt: .distantPast,
                exercises: [.init(exerciseID: exerciseID, name: "", sets: sets)])
        ]).lifts.first?.lines.first?.chips ?? []
    }

    /// The columns of a hold, carry, piece of cardio or assisted lift, whose
    /// sets read "0:45", "70 × 40 yd", "500 m in 1:58" or "−40 × 8"; nil
    /// for a lift in weight and reps.
    static func measuredColumns(_ exerciseID: String, sets: [SetInput]) -> SetColumns? {
        guard let exercise = Catalog.exercise(exerciseID),
            exercise.tracking.isMeasured || exercise.tracking == .assistedReps
        else { return nil }
        return exercise.columns(of: sets)
    }

    /// "Squat", "Squat · Upper", "Squat, twice", "Squat, 3 times".
    static func names(_ names: [String]) -> String? {
        var unique: [String] = []
        for name in names where !unique.contains(name) { unique.append(name) }
        guard unique.count == 1, let name = unique.first, names.count > 1 else {
            return unique.isEmpty ? nil : unique.joined(separator: " · ")
        }
        return names.count == 2 ? "\(name), twice" : "\(name), \(names.count) times"
    }

    /// "185 × 8 @ 8", "BW × 12", "45 s", "25 × 1:30".
    static func text(_ set: SetInput) -> String {
        guard set.reps == nil, let seconds = set.durationS else { return PersonalBest.setText(set) }
        let whole = Int(seconds.rounded())
        let time = whole < 60 ? "\(whole) s" : "\(whole / 60):" + String(format: "%02d", whole % 60)
        guard let load = set.loadLb, load > 0 else { return time }
        return "\(loadText(load)) × \(time)"
    }

    /// The heaviest working set with a load, and the most reps at that load.
    static func top(_ sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type != .warmup && ($0.loadLb ?? 0) > 0 && ($0.reps ?? 0) > 0 }.max { lhs, rhs in
            lhs.loadLb == rhs.loadLb ? (lhs.reps ?? 0) < (rhs.reps ?? 0) : (lhs.loadLb ?? 0) < (rhs.loadLb ?? 0)
        }
    }
}

extension DaySummary.Entry {
    init(_ workout: Workout) {
        self.init(
            workoutID: workout.id, name: workout.name, startedAt: workout.startedAt,
            exercises: workout.orderedExercises.map { exercise in
                Exercise(
                    exerciseID: exercise.exerciseID, name: exercise.name,
                    sets: exercise.orderedSets.filter(\.isLogged).map(\.input))
            })
    }
}
