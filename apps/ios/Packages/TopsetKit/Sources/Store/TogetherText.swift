import Contracts
import Foundation
import Training

/// What the app says about a program run with friends, on Train, on Friends and over the pins.
public enum TogetherText {
    /// Who has done more this week, in words: "Maya is one ahead", "You’re two ahead", "You both did all four".
    public static func title(_ week: TogetherWeek, now: Date = .now, calendar: Calendar = .current) -> String {
        guard week.me.week != nil else {
            return week.me.startsOn.map {
                String(localized: "You start \(DayText.when($0, now: now, calendar: calendar))")
            } ?? with(week.friends)
        }
        let beside = week.friends.filter(\.counts)
        guard !beside.isEmpty else {
            guard week.friends.count == 1, let friend = week.friends.first, let name = friend.name else {
                return with(week.friends)
            }
            if let start = friend.startsOn {
                return String(localized: "\(name) starts \(DayText.when(start, now: now, calendar: calendar))")
            }
            return friend.week == nil
                ? String(localized: "\(name) finished the program") : String(localized: "You’re training with \(name)")
        }
        return standing(week.me, beside)
    }

    private static func standing(_ me: TogetherWeek.Person, _ friends: [TogetherWeek.Person]) -> String {
        let all = [me] + friends
        if all.allSatisfy({ !$0.places.isEmpty && $0.done == $0.places.count }) {
            let count = word(me.done)
            return friends.count == 1
                ? String(localized: "You both did all \(count)") : String(localized: "You all did all \(count)")
        }
        let most = friends.map(\.done).max() ?? 0
        let leaders = friends.filter { $0.done == most }.compactMap(\.name)
        if me.done > most { return String(localized: "You’re \(word(me.done - most)) ahead") }
        if me.done == most {
            return leaders.count == friends.count
                ? friends.count == 1
                    ? String(localized: "You’re level with \(leaders.joined())") : String(localized: "You’re all level")
                : String(localized: "You’re level with \(list(leaders))")
        }
        let ahead = word(most - me.done)
        return leaders.count == 1
            ? String(localized: "\(list(leaders)) is \(ahead) ahead")
            : String(localized: "\(list(leaders)) are \(ahead) ahead")
    }

    /// "Light Upper, yesterday": the last workout a friend did, with whose it was when there are several; which
    /// week they are in before any.
    public static func detail(_ week: TogetherWeek, now: Date = .now, calendar: Calendar = .current) -> String {
        let done = week.friends.flatMap { friend in
            friend.places.compactMap { place in place.doneOn.map { (friend: friend, place: place, on: $0) } }
        }
        guard let last = done.max(by: { $0.on < $1.on }) else {
            return String(localized: "No workouts from \(list(week.friends.compactMap(\.name))) yet this week")
        }
        // A friend further east can already be on tomorrow.
        let day = min(last.on, LocalDate.string(for: now, calendar: calendar))
        let when = DayText.when(day, now: now, calendar: calendar)
        guard week.friends.count > 1, let name = last.friend.name else { return "\(last.place.name), \(when)" }
        return "\(name): \(last.place.name), \(when)"
    }

    /// "Strength and Size · Week 3 of 8"; the name alone when people are in different weeks, which stand
    /// under their faces then.
    public static func program(_ week: TogetherWeek) -> String {
        guard !hasDifferentWeeks(week), let own = week.me.week else { return week.programName }
        return String(localized: "\(week.programName) · Week \(own) of \(week.me.weeks)")
    }

    public static func hasDifferentWeeks(_ week: TogetherWeek) -> Bool {
        week.friends.contains { $0.week != week.me.week || $0.weeks != week.me.weeks }
    }

    /// Which week someone is in, or what stands in its place: "Week 1 of 8", "Starts Monday", "Finished".
    public static func week(
        of person: TogetherWeek.Person, now: Date = .now, calendar: Calendar = .current
    ) -> String {
        if let week = person.week {
            return person.sharesDays
                ? String(localized: "Week \(week) of \(person.weeks)") : String(localized: "Days kept private")
        }
        return person.startsOn.map {
            String(localized: "Starts \(DayText.when($0, now: now, calendar: calendar))")
        } ?? String(localized: "Finished")
    }

    /// "Next is Heavy Upper, on Monday", once the week is done.
    public static func next(_ next: TogetherWeek.Next, now: Date = .now, calendar: Calendar = .current) -> String {
        let when = DayText.when(LocalDate.string(for: next.date, calendar: calendar), now: now, calendar: calendar)
        let days =
            calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: next.date)
            ).day ?? 0
        return days > 1
            ? String(localized: "Next is \(next.day.name), on \(when)")
            : String(localized: "Next is \(next.day.name), \(when)")
    }

    /// The question before a program stops being one with friends.
    public static let stopTitle = String(localized: "Stop training together?")
    public static let stopDetail = String(
        localized: "Your link stops working and you leave each other’s week. You each keep the program.")
    /// The link's name in the share sheet.
    public static func link(to program: String) -> String { String(localized: "Train \(program) with me") }

    /// "With Maya", "With Maya, Jo, and Riley".
    static func with(_ friends: [TogetherWeek.Person]) -> String {
        String(localized: "With \(list(friends.compactMap(\.name)))")
    }

    private static func list(_ names: [String]) -> String { names.formatted(.list(type: .and)) }

    private static let words: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        return formatter
    }()

    /// "one", "four".
    private static func word(_ number: Int) -> String {
        words.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}
