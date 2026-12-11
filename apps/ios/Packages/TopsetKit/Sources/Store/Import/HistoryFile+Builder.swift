import Foundation

extension HistoryFile {
    /// Gathers set rows into workouts: rows sharing a start time and workout
    /// name are one workout, and rows naming the same exercise in it are one
    /// exercise, in the order the file lists them.
    struct Builder {
        let columns: Columns
        let unit: Unit
        let dates: DateReader
        private(set) var skipped = 0
        private var order: [String] = []
        private var byKey: [String: Workout] = [:]

        init(columns: Columns, unit: Unit, timeZone: TimeZone) {
            self.columns = columns
            self.unit = unit
            dates = DateReader(timeZone: timeZone)
        }

        mutating func add(_ row: [String]) {
            guard let started = columns.value(columns.date, in: row).flatMap(dates.date),
                let name = columns.value(columns.exercise, in: row),
                let set = loggedSet(row)
            else {
                skipped += 1
                return
            }
            let title = columns.value(columns.workout, in: row) ?? "Workout"
            let key = "\(started.timeIntervalSince1970)|\(title)"
            var workout = byKey[key] ?? newWorkout(title, startedAt: started, row: row)
            if byKey[key] == nil { order.append(key) }
            if let index = workout.exercises.firstIndex(where: { $0.name == name }) {
                workout.exercises[index].sets.append(set)
            } else {
                let exerciseID = columns.value(columns.exerciseID, in: row)
                workout.exercises.append(Exercise(name: name, exerciseID: exerciseID, sets: [set]))
            }
            byKey[key] = workout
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
        private func loggedSet(_ row: [String]) -> LoggedSet? {
            guard let count = columns.value(columns.reps, in: row).flatMap({ Double($0) }), count.isFinite, count >= 1
            else { return nil }
            let reps = Int(count.rounded())
            let kind = columns.value(columns.kind, in: row)?.lowercased() ?? ""
            let load = columns.value(columns.weight, in: row).flatMap { Double($0) }.flatMap {
                $0 > 0 && $0.isFinite ? $0 : nil
            }
            return LoggedSet(
                isWarmup: ["w", "warmup", "warm-up", "warm_up"].contains(kind),
                loadLb: load.map(unit.pounds),
                reps: min(reps, 100),
                rpe: columns.value(columns.rpe, in: row).flatMap { Double($0) }.flatMap(Self.rpe)
            )
        }

        /// True RPE as Topset stores it: 6, then half steps from 7 to 10.
        static func rpe(_ value: Double) -> Double? {
            let snapped = (value * 2).rounded() / 2
            guard snapped >= 6, snapped <= 10 else { return nil }
            return snapped < 7 ? 6 : snapped
        }
    }
}
