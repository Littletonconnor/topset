import Foundation
import Training

extension HistoryFile {
    /// Gathers set rows into workouts: rows sharing a start time and workout
    /// name are one workout, and rows naming the same exercise in it are one
    /// exercise, in the order the file lists them.
    struct Builder {
        let columns: Columns
        let unit: Unit
        let dates: DateReader
        private(set) var skipped = 0
        /// The raw loads, for telling kilograms from pounds when the header doesn't say.
        private(set) var loads = LoadEvidence()
        private var order: [String] = []
        private var byKey: [String: Workout] = [:]
        /// Each start date read once: every set of a workout repeats it.
        private var startDates: [String: Date?] = [:]
        /// Each workout's superset letters, by the file's own mark ("A", Hevy's "0").
        private var letters: [String: [String: String]] = [:]

        init(columns: Columns, unit: Unit, timeZone: TimeZone) {
            self.columns = columns
            self.unit = unit
            dates = DateReader(timeZone: timeZone)
        }

        mutating func add(_ row: [String]) {
            guard let started = columns.value(columns.date, in: row).flatMap({ startDate($0) }),
                let name = columns.value(columns.exercise, in: row),
                let set = loggedSet(row)
            else {
                skipped += 1
                return
            }
            let written = columns.value(columns.workout, in: row) ?? "Workout"
            let title = columns.source == .macroFactor ? Self.dayName(written) : written
            let key = "\(started.timeIntervalSince1970)|\(title)"
            var workout = byKey[key] ?? newWorkout(title, startedAt: started, row: row)
            if byKey[key] == nil { order.append(key) }
            if let index = workout.exercises.firstIndex(where: { $0.name == name }) {
                workout.exercises[index].sets.append(set)
            } else {
                let exerciseID = columns.value(columns.exerciseID, in: row)
                let superset = columns.value(columns.superset, in: row).map { supersetLetter($0, workout: key) }
                workout.exercises.append(Exercise(name: name, exerciseID: exerciseID, sets: [set], superset: superset))
            }
            byKey[key] = workout
        }

        /// A date with no time, as MacroFactor writes, is placed at noon so the
        /// workout lands on its own day in every nearby time zone.
        private mutating func startDate(_ text: String) -> Date? {
            if let known = startDates[text] { return known }
            let date = dates.date(text).map { text.contains(":") ? $0 : $0.addingTimeInterval(12 * 3600) }
            startDates[text] = .some(date)
            return date
        }

        private static let supersetLetters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init)

        /// The letter for a file's superset mark: "A" for the workout's first
        /// superset, "B" for its second, whatever the file calls them.
        private mutating func supersetLetter(_ mark: String, workout key: String) -> String {
            var marks = letters[key, default: [:]]
            if let letter = marks[mark] { return letter }
            let letter = Self.supersetLetters[min(marks.count, Self.supersetLetters.count - 1)]
            marks[mark] = letter
            letters[key] = marks
            return letter
        }

        func workouts() -> [Workout] {
            order.compactMap { byKey[$0] }.sorted { $0.startedAt < $1.startedAt }
        }

        private func newWorkout(_ title: String, startedAt: Date, row: [String]) -> Workout {
            let ended =
                columns.value(columns.end, in: row).flatMap(dates.date)
                ?? columns.value(columns.duration, in: row).flatMap(DateReader.seconds).map {
                    startedAt.addingTimeInterval($0)
                }
            let note = columns.value(columns.note, in: row)
            return Workout(
                name: String(title.prefix(80)), startedAt: startedAt, endedAt: ended,
                note: note.map { String($0.prefix(2000)) }, exercises: [])
        }

        /// A rep-based set, or nil for timed and distance rows and rows with no reps.
        private mutating func loggedSet(_ row: [String]) -> LoggedSet? {
            guard let count = columns.value(columns.reps, in: row).flatMap({ Double($0) }), count.isFinite, count >= 1
            else { return nil }
            let reps = Int(count.rounded())
            let kind = columns.value(columns.kind, in: row)?.lowercased() ?? ""
            let raw = columns.value(columns.weight, in: row).flatMap { Double($0) }.flatMap {
                $0 > 0 && $0.isFinite ? $0 : nil
            }
            if let raw { loads.add(raw) }
            let base = columns.value(columns.baseWeight, in: row).flatMap { Double($0) }.flatMap {
                $0 > 0 && $0.isFinite ? $0 : nil
            }
            let pounds = Self.total(raw, in: unit, base: base, in: columns.baseUnit ?? unit)
            var rpe = columns.value(columns.rpe, in: row).flatMap { Double($0) }.flatMap(Self.rpe)
            if rpe == nil { rpe = columns.value(columns.rir, in: row).flatMap { Double($0) }.flatMap(Self.rpeFromRIR) }
            if rpe == nil, kind.contains("failure") { rpe = 10 }
            return LoggedSet(isWarmup: Self.warmups.contains(kind), loadLb: pounds, reps: min(reps, 100), rpe: rpe)
        }

        /// MacroFactor names a workout "Program (Day)"; the day is the name
        /// the lifter knows it by: "Push/Pull/Legs (Push)" → "Push".
        static func dayName(_ title: String) -> String {
            guard let open = title.lastIndex(of: "("), let close = title.lastIndex(of: ")"), open < close else {
                return title
            }
            let day = title[title.index(after: open)..<close].trimmingCharacters(in: .whitespaces)
            return day.isEmpty ? title : day
        }

        /// How each app marks a warm-up: Strong's "W", Hevy's "warmup",
        /// MacroFactor's "Warm-Up Set", Fitbod's isWarmup "true".
        static let warmups: Set<String> = ["w", "warmup", "warm-up", "warm_up", "warm-up set", "warmup set", "true"]

        /// The plates plus a machine's own weight, in pounds: to 0.1 lb, or in
        /// full from kilograms, so 82.5 kg reads back as 82.5.
        static func total(_ load: Double?, in unit: Unit, base: Double?, in baseUnit: Unit) -> Double? {
            guard load != nil || base != nil else { return nil }
            guard unit == baseUnit else { return unit.pounds(load ?? 0) + baseUnit.pounds(base ?? 0) }
            let total = (load ?? 0) + (base ?? 0)
            return unit == .kilograms ? unit.pounds(total) : (total * 10).rounded() / 10
        }

        /// RPE from reps in reserve: 10 − RIR, whole. Four or more reps left is
        /// RPE 6, the bottom of the scale, which already means "4 or more".
        static func rpeFromRIR(_ rir: Double) -> Double? {
            guard rir.isFinite, rir >= 0 else { return nil }
            return rir >= 4 ? 6 : RPE.whole(10 - rir)
        }

        /// True RPE as Topset stores it: a whole number from 6 to 10.
        /// A half step from Strong or Hevy rounds up (8.5 → 9).
        static func rpe(_ value: Double) -> Double? {
            RPE.whole(value)
        }
    }
}
