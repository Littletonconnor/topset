import Activities
import Foundation

/// What Next workout shows, picked from the snapshot in one order: a workout
/// running, one finished today, today's plan, the next planned day, a
/// finished program, and nothing planned. Each state has one eyebrow, one
/// title and one line, so every size reads the same way.
nonisolated enum TodayState: Equatable {
    case running(WidgetSnapshot.Running)
    case done(WidgetSnapshot.Done)
    case today(WidgetSnapshot.Session)
    case rest(WidgetSnapshot.Session)
    case finished(String)
    case noProgram

    init(_ snapshot: WidgetSnapshot, now: Date, calendar: Calendar = .current) {
        let today = LocalDateText.string(for: now, calendar: calendar)
        if let running = snapshot.running {
            self = .running(running)
        } else if let done = snapshot.doneToday {
            self = .done(done)
        } else if let next = snapshot.next {
            self = next.localDate == today || next.localDate.isEmpty ? .today(next) : .rest(next)
        } else if let program = snapshot.finishedProgram {
            self = .finished(program)
        } else {
            self = .noProgram
        }
    }

    /// The session this state is about, when it has one.
    var session: WidgetSnapshot.Session? {
        switch self {
        case .today(let session), .rest(let session): session
        default: nil
        }
    }

    /// "Today · Week 3 of 8", "In progress · 18 min", "Rest day". Short
    /// drops the program's length: "Today · Week 3".
    func eyebrow(now: Date, short: Bool = false) -> String {
        switch self {
        case .running(let running): "In progress · \(Self.minutes(since: running.startedAt, now: now)) min"
        case .done: "Done today"
        case .today(let session):
            session.week.map { "Today · \(short ? $0.components(separatedBy: " of ")[0] : $0)" } ?? "Today"
        case .rest: "Rest day"
        case .finished: "Program finished"
        case .noProgram: "No program"
        }
    }

    /// The big words: the workout's name, or what to do next.
    var title: String {
        switch self {
        case .running(let running): running.name
        case .done(let done): done.name
        case .today(let session), .rest(let session): session.name
        case .finished(let name): name
        case .noProgram: "Ask your AI for a program"
        }
    }

    /// The line under the title.
    func detail(now: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .running(let running): "\(running.setsDone) of \(running.setsTotal) sets"
        case .done(let done): done.detail
        case .today(let session): Self.size(session)
        case .rest(let session): "\(WidgetText.when(session, now: now, calendar: calendar)) · \(Self.size(session))"
        case .finished: "Ask your AI for the next block."
        case .noProgram: "Or start an empty workout in Topset."
        }
    }

    /// Lock Screen inline: "Deadlift today", "Upper on Friday".
    func inline(now: Date, calendar: Calendar = .current) -> String {
        switch self {
        case .running(let running): [running.exercise, running.setText].compactMap(\.self).joined(separator: " · ")
        case .done(let done): "Done · \(done.name)"
        case .today(let session): "\(session.name) today"
        case .rest(let session): "\(session.name) on \(WidgetText.when(session, now: now, calendar: calendar))"
        case .finished: "Program finished"
        case .noProgram: "No program yet"
        }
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
