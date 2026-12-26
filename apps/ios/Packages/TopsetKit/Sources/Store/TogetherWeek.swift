import Contracts
import Foundation
import SwiftData
import Training

/// The running program's week for the lifter and the friends on it: who has done which workouts. The lifter's
/// own side comes from the phone, so a workout just finished shows at once; friends' come from the last sync.
public struct TogetherWeek: Equatable, Sendable {
    /// One of the week's workouts.
    public struct Place: Equatable, Sendable, Identifiable {
        public let dayKey: String
        public let name: String
        /// The day it was done on, "2026-12-26"; nil while it is still to do.
        public let doneOn: String?

        public var id: String { dayKey }
        public var isDone: Bool { doneOn != nil }
    }

    /// Someone running the program, in their own week of it.
    public struct Person: Equatable, Sendable, Identifiable {
        public let id: String
        /// "Maya"; nil for the lifter.
        public let name: String?
        /// Their place among the lifter's friends, which picks their colour; the lifter is 0.
        public let place: Int
        /// Nil before their first day and after their last.
        public let week: Int?
        public let weeks: Int
        /// "2026-12-28" while their first day is ahead.
        public let startsOn: String?
        public let sharesDays: Bool
        /// The workouts done, in the order they were done, then the ones still to do.
        public let places: [Place]

        public var isMe: Bool { name == nil }
        public var done: Int { places.count(where: \.isDone) }
        /// They are in a week of the program and share their days, so theirs can stand beside the lifter's.
        public var counts: Bool { week != nil && sharesDays }
    }

    public let programID: String
    public let programName: String
    public let me: Person
    public let friends: [Person]
    /// The lifter's workout up next; nil once the program has none left.
    public let next: Next?

    /// A workout to start, or one to look forward to.
    public struct Next: Equatable, Sendable {
        public let day: ProgramDay
        public let date: Date
        /// It belongs to the week on the pins, so it can start now.
        public let isThisWeek: Bool
    }

    public var people: [Person] { [me] + friends }

    /// The most people who can run one program together: the server refuses a fifth.
    public static let mostPeople = 4
    public var isFull: Bool { people.count >= Self.mostPeople }
}

extension TogetherWeek {
    /// The running program with the friends on it; nil while the lifter runs it alone.
    @MainActor
    public static func read(in context: ModelContext, now: Date = .now) -> TogetherWeek? {
        guard let state = FriendsBook(context: context).state(),
            let program = ProgramBook(context: context).activeProgram(),
            let plan = program.current?.plan, let calendar = program.calendar
        else { return nil }
        let tab = state.tab
        guard let together = tab.together, together.programID == program.id, !together.partners.isEmpty else {
            return nil
        }
        let interval = DateInterval(
            start: calendar.firstDate(week: calendar.currentWeek(now: now)), end: .distantFuture)
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        let log = ProgramLog(programID: program.id, workouts: workouts)
        let changes = ProgramBook(context: context).changesAhead(in: program)
        let next = calendar.upNext(plan.days, log: log, from: now, changes: changes)
        return TogetherWeek(
            programID: program.id, programName: program.name,
            me: Person(plan.days, calendar: calendar, log: log, now: now),
            friends: friends(together.partners, places: FriendRecord.places(tab.people)),
            next: next.map { next in
                Next(
                    day: next.day, date: next.date,
                    isThisWeek: calendar.hasStarted(now: now)
                        && calendar.week(of: next.date) == calendar.currentWeek(now: now))
            })
    }

    static func friends(_ partners: [ProgramPartnerRecord], places: [String: Int]) -> [Person] {
        partners.enumerated().map { index, partner in
            Person(partner, place: places[partner.athleteID] ?? index + 1)
        }
    }
}

extension TogetherWeek.Person {
    /// The lifter's own week.
    init(_ days: [ProgramDay], calendar: ProgramCalendar, log: ProgramLog, now: Date) {
        let started = calendar.hasStarted(now: now)
        let week = calendar.currentWeek(now: now)
        let done = started ? calendar.done(week: week, days: days, log: log) : [:]
        // Swift's sort may reorder ties, so two done on one day keep the program's order by hand.
        let first = days.enumerated().filter { done[$0.element.dayKey] != nil }.sorted { lhs, rhs in
            let (left, right) = (done[lhs.element.dayKey] ?? now, done[rhs.element.dayKey] ?? now)
            return left == right ? lhs.offset < rhs.offset : left < right
        }
        let places = first.map(\.element) + days.filter { done[$0.dayKey] == nil }
        self.init(
            id: "me", name: nil, place: 0, week: started ? week : nil, weeks: calendar.weeks,
            startsOn: started ? nil : LocalDate.string(for: calendar.firstDay), sharesDays: true,
            places: places.map { day in
                .init(dayKey: day.dayKey, name: day.name, doneOn: done[day.dayKey].map { LocalDate.string(for: $0) })
            })
    }

    /// A friend's week, as the server sent it.
    init(_ partner: ProgramPartnerRecord, place: Int) {
        let names = Dictionary(partner.days.map { ($0.dayKey, $0.name) }) { first, _ in first }
        let done = partner.done.compactMap { workout in
            names[workout.dayKey].map {
                TogetherWeek.Place(dayKey: workout.dayKey, name: $0, doneOn: workout.localDate)
            }
        }
        let keys = Set(done.map(\.dayKey))
        let left = partner.days.filter { !keys.contains($0.dayKey) }
            .map { TogetherWeek.Place(dayKey: $0.dayKey, name: $0.name, doneOn: nil) }
        self.init(
            id: partner.athleteID, name: partner.firstName, place: place, week: partner.week, weeks: partner.weeks,
            startsOn: partner.startsOn, sharesDays: partner.sharesDays, places: done + left)
    }
}
