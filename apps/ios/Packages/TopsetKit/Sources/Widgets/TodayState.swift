import Activities
import Foundation

/// What Next workout shows, picked from the snapshot in one order: a workout
/// running, the date's plan, the next planned day, a workout finished today with
/// nothing after it, a finished program, and nothing planned. As on Today, a
/// workout just done makes way for the one after it. It goes by the date shown,
/// so it moves on at midnight and past a missed day before Topset is opened. Each state has one eyebrow, one
/// title and one line, so every size reads the same way.
nonisolated enum TodayState: Equatable {
    case running(WidgetSnapshot.Running)
    case done(WidgetSnapshot.Done)
    case today(WidgetSnapshot.Session)
    case later(WidgetSnapshot.Session)
    case finished(String)
    case noProgram

    init(_ snapshot: WidgetSnapshot, now: Date, calendar: Calendar = .current) {
        let today = LocalDateText.string(for: now, calendar: calendar)
        if let running = snapshot.running {
            self = .running(running)
        } else if let next = snapshot.session(on: today) {
            self = next.localDate == today || next.localDate.isEmpty ? .today(next) : .later(next)
        } else if let done = snapshot.doneToday, (done.localDate ?? today) == today {
            self = .done(done)
        } else if let program = snapshot.finishedProgram, (snapshot.finishedOn ?? today) <= today {
            self = .finished(program)
        } else {
            self = .noProgram
        }
    }

    /// The session this state is about, when it has one.
    var session: WidgetSnapshot.Session? {
        switch self {
        case .today(let session), .later(let session): session
        default: nil
        }
    }

    /// The lift to draw: the first of the day, the one the next set is on, or
    /// for a workout with neither, the lift everyone knows.
    var liftID: String {
        switch self {
        case .today(let session), .later(let session): session.exercises.first?.id ?? Self.anyLift
        case .running(let running): running.exerciseID ?? Self.anyLift
        case .done, .finished, .noProgram: Self.anyLift
        }
    }

    private static let anyLift = "back-squat"

    /// "Set 2 of 3 · 315 × 5", while a workout runs.
    var nextSet: String? {
        guard case .running(let running) = self else { return nil }
        let parts = [running.setText, running.figure].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// "Today", "In progress", "Next · Friday": a word or two over the title.
    func eyebrow(now: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .running: "In progress"
        case .done: "Done today"
        case .today: "Today"
        case .later(let session): "Next · \(WidgetText.when(session, now: now, calendar: calendar))"
        case .finished: "Program done"
        case .noProgram: "Today"
        }
    }

    /// The big words: the workout's name, or what to do next.
    var title: String {
        switch self {
        case .running(let running): running.name
        case .done(let done): done.name
        case .today(let session), .later(let session): session.name
        case .finished(let name): name
        case .noProgram: "Workout"
        }
    }

    /// The line under the title.
    var detail: String {
        switch self {
        case .running(let running): "\(running.setsDone) of \(running.setsTotal) sets"
        case .done(let done): done.detail
        case .today(let session), .later(let session): Self.size(session)
        case .finished: "Plan the next block"
        case .noProgram: "Log lifts as you go"
        }
    }

    /// The one line under the title on the Lock Screen: "6 exercises",
    /// "Friday", "14 of 22 sets".
    func short(now: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .today(let session): Self.exerciseCount(session)
        case .later(let session): WidgetText.when(session, now: now, calendar: calendar)
        case .done: "Done today"
        default: detail
        }
    }

    /// Lock Screen inline, beside the date: "Upper B today",
    /// "Upper B on Friday". The workout itself is in the Live Activity.
    func inline(now: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .running(let running): "\(running.name) today"
        case .done: "Done today"
        case .today(let session): "\(session.name) today"
        case .later(let session): "\(session.name) on \(WidgetText.when(session, now: now, calendar: calendar))"
        case .finished: "Program done"
        case .noProgram: "Start a workout"
        }
    }

    /// "Bench Press 185 lb", or its target when no load is set.
    static func lift(_ exercise: WidgetSnapshot.Session.Exercise) -> String {
        [exercise.name, exercise.load ?? exercise.target].joined(separator: " ")
    }

    /// "5 exercises · 45 min", without the minutes when the plan has none.
    static func size(_ session: WidgetSnapshot.Session) -> String {
        let exercises = exerciseCount(session)
        return session.minutes.map { "\(exercises) · \($0) min" } ?? exercises
    }

    private static func exerciseCount(_ session: WidgetSnapshot.Session) -> String {
        let count = session.exercises.count
        return count == 1 ? "1 exercise" : "\(count) exercises"
    }

    static func minutes(since start: Date, now: Date) -> Int {
        max(Int(now.timeIntervalSince(start) / 60), 0)
    }
}
