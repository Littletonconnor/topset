import Activities
import Foundation

/// What Next workout shows, picked from the snapshot in one order: a workout
/// running, today's plan, the next planned day, a workout finished today with
/// nothing after it, a finished program, and nothing planned. As on Today, a
/// workout just done makes way for the one after it. Each state has one eyebrow, one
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
        } else if let next = snapshot.next {
            self = next.localDate == today || next.localDate.isEmpty ? .today(next) : .later(next)
        } else if let done = snapshot.doneToday {
            self = .done(done)
        } else if let program = snapshot.finishedProgram {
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

    /// The first exercise and its load or target: "Bench Press 185 lb".
    static func first(_ session: WidgetSnapshot.Session) -> String? {
        session.exercises.first.map { [$0.name, $0.load ?? $0.target].joined(separator: " ") }
    }

    /// "5 exercises · 45 min", without the minutes when the plan has none.
    static func size(_ session: WidgetSnapshot.Session) -> String {
        let count = session.exercises.count
        let exercises = count == 1 ? "1 exercise" : "\(count) exercises"
        return session.minutes.map { "\(exercises) · \($0) min" } ?? exercises
    }

    /// "Deadlift · 3 × 3–5 · 315 lb" for an exercise's row.
    static func line(_ exercise: WidgetSnapshot.Session.Exercise) -> String {
        [exercise.target, exercise.load].compactMap(\.self).joined(separator: " · ")
    }

    static func minutes(since start: Date, now: Date) -> Int {
        max(Int(now.timeIntervalSince(start) / 60), 0)
    }
}
