import ActivityKit
import Foundation

/// The running workout as the Lock Screen and Dynamic Island show it. The app
/// starts it when a workout opens and updates it on every write; it stays
/// small (well under ActivityKit's 4 KB) and holds only what the views draw.
public nonisolated struct WorkoutActivityAttributes: ActivityAttributes, Sendable {
    public nonisolated struct ContentState: Codable, Hashable, Sendable {
        /// "Push A".
        public var name: String
        public var setsDone: Int
        public var setsTotal: Int
        /// The next set to log; nil when every set is done.
        public var next: NextSet?
        /// "Deadlift done · top set 315 × 5", while the next set opens another
        /// exercise; nil mid-exercise.
        public var finished: String?
        /// When the rest timer reaches zero; nil when no timer runs. It stays
        /// set after zero until the next set, so the Lock Screen can say how
        /// long the rest has run over.
        public var restEndsAt: Date?
        /// The length the running rest timer started with.
        public var restSeconds: Int

        public init(
            name: String, setsDone: Int, setsTotal: Int, next: NextSet?, finished: String? = nil, restEndsAt: Date?,
            restSeconds: Int
        ) {
            self.name = name
            self.setsDone = setsDone
            self.setsTotal = setsTotal
            self.next = next
            self.finished = finished
            self.restEndsAt = restEndsAt
            self.restSeconds = restSeconds
        }

        /// The rest timer's span, while it runs at `now`.
        public func rest(at now: Date) -> ClosedRange<Date>? {
            guard let restEndsAt, restEndsAt > now else { return nil }
            return restEndsAt.addingTimeInterval(-TimeInterval(max(restSeconds, 1)))...restEndsAt
        }

        /// What the activity is showing at `now`. The view asks again when the
        /// system redraws it at the stale date, which is the end of the rest.
        public func phase(at now: Date) -> Phase {
            if isEmpty { return .empty }
            guard next != nil else { return .allLogged }
            if let span = rest(at: now) { return .resting(span) }
            if let restEndsAt, now.timeIntervalSince(restEndsAt) < Self.restOverLimit {
                return .restOver(since: restEndsAt)
            }
            return .ready
        }

        /// How long "Rest over" stays up, as on the workout screen's dock.
        public static let restOverLimit: TimeInterval = 300

        /// When the system should redraw the activity on its own, without the
        /// app running: the end of the rest, so it turns into "Rest over", and
        /// then the end of "Rest over", so it turns back into the next set.
        public func staleDate(at now: Date) -> Date? {
            switch phase(at: now) {
            case .resting(let span): span.upperBound
            case .restOver(let since): since.addingTimeInterval(Self.restOverLimit)
            default: nil
            }
        }

        /// A workout with no exercises yet, such as a quick start.
        public var isEmpty: Bool { setsTotal == 0 }

        /// "4 of 15 sets".
        public var progressText: String { "\(setsDone) of \(setsTotal) sets" }

        /// "Deadlift · 4 of 13 sets": the line above the headline.
        public var eyebrow: String {
            if let finished { return finished }
            guard let next else { return "\(name) · \(progressText)" }
            return "\(next.exercise) · \(progressText)"
        }

        /// "of 2:30": the length of the running rest, under its label.
        public var restLength: String {
            let seconds = max(restSeconds, 0)
            return String(localized: "of \(seconds / 60):\(String(format: "%02d", seconds % 60))")
        }

        /// "Set 3", or "Warm-up": the compact island once the rest is over.
        public var upNow: String {
            guard let next else { return String(localized: "Go") }
            if let part = next.part { return part == .drop ? String(localized: "Drop") : String(localized: "Mini set") }
            guard let number = next.number else { return String(localized: "Warm-up") }
            return String(localized: "Set \(number)")
        }

        /// "Set 3 is up", or "Warm-up is up".
        public var upNowLine: String { String(localized: "\(upNow) is up") }

        /// Whether ✓ can log the next set as shown; otherwise a tap opens the app.
        public var canLog: Bool { next?.missing == nil }

        /// "Log set 2", or "Log warm-up".
        public var logTitle: String {
            if let part = next?.part { return part == .drop ? "Log drop" : "Log mini set" }
            guard let number = next?.number else { return "Log warm-up" }
            return "Log set \(number)"
        }
    }

    /// The set the Log button writes, as the workout page shows it.
    public nonisolated struct NextSet: Codable, Hashable, Sendable {
        /// "Deadlift".
        public var exercise: String
        /// Its catalog id, for the drawing.
        public var exerciseID: String
        /// The working set's number from 1; nil for a warm-up.
        public var number: Int?
        /// The exercise's working sets.
        public var count: Int
        /// "315 × 5", "8 reps" or "45 s".
        public var figure: String
        /// "Target 3–5 reps @ 8"; nil with no plan.
        public var target: String?
        /// "305 × 5 · 5 · 4"; nil the first time.
        public var lastTime: String?
        /// A mini set or drop after a working set; nil for any other set.
        public var part: Part?
        /// What the set still needs before it can log; nil when ✓ can log it.
        public var missing: Missing?
        /// The plates to put on each side, as stamped; nil for a lift without a bar.
        public var plates: [Double]?
        /// Which gym's plates those are.
        public var plateSet: PlateSet?

        /// A weight, reps or time to type in the app first.
        public enum Missing: String, Codable, Hashable, Sendable {
            case number
        }

        /// A gym's plates have other sizes and colours in each unit.
        public enum PlateSet: String, Codable, Hashable, Sendable {
            case pounds
            case kilograms
        }

        /// The kinds of set that follow a working set in rest-pause, myo-reps and drop sets.
        public enum Part: String, Codable, Hashable, Sendable {
            case mini
            case drop
        }

        public init(
            exercise: String, exerciseID: String, number: Int?, count: Int, figure: String, target: String?,
            lastTime: String?, part: Part? = nil, missing: Missing? = nil, plates: [Double]? = nil,
            plateSet: PlateSet? = nil
        ) {
            self.exercise = exercise
            self.exerciseID = exerciseID
            self.number = number
            self.count = count
            self.figure = figure
            self.target = target
            self.lastTime = lastTime
            self.part = part
            self.missing = missing
            self.plates = plates
            self.plateSet = plateSet
        }

        /// "set 2 of 3", or "warm-up".
        public var place: String {
            if let part { return part == .drop ? "drop" : "mini set" }
            guard let number else { return "warm-up" }
            return "set \(number) of \(count)"
        }

        /// "Deadlift · set 2 of 3".
        public var title: String { "\(exercise) · \(place)" }

        /// "Deadlift, set 2 of 3": the line over the figure on the Lock Screen.
        public var heading: String { "\(exercise), \(place)" }

        /// "Target 3–5 reps @ 8 · Last time 305 × 5 · 5 · 4", or nil with neither.
        public var readyLine: String? {
            let parts = [target, lastTime.map { String(localized: "Last time \($0)") }].compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }

        /// "Deadlift, set 2 of 3: 315 × 5.": what the Live Activity says when a rest ends.
        public var alertBody: String { String(localized: "\(exercise), \(place): \(figure).") }
    }

    /// The five ways the activity looks.
    public nonisolated enum Phase: Hashable, Sendable {
        /// No exercises yet: Add an exercise.
        case empty
        /// A set to log and no rest running.
        case ready
        /// The rest counting down; the span drives the draining bar.
        case resting(ClosedRange<Date>)
        /// The rest reached zero at this time and no set has been logged since.
        case restOver(since: Date)
        /// Every set logged: Finish in Topset.
        case allLogged
    }

    /// "ses_…": the workout this activity follows.
    public var workoutID: String
    public var startedAt: Date

    public init(workoutID: String, startedAt: Date) {
        self.workoutID = workoutID
        self.startedAt = startedAt
    }
}
