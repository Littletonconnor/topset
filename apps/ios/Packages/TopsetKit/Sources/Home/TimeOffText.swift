import Foundation
import Store

/// The words for picking a program up after a missed week.
enum TimeOffText {
    static func title(_ off: TimeOff) -> String {
        off.isUnfinished
            ? String(localized: "Week \(off.week) isn’t finished") : String(localized: "You missed week \(off.week)")
    }

    /// "Do it now and your program ends January 31, not January 24."
    static func detail(_ off: TimeOff) -> String {
        let (later, sooner) = (day(off.endsPickedUp), day(off.ends))
        // Past the last week, only a week left half done can still be picked up.
        if off.now == nil { return String(localized: "Start it again and your program ends \(later).") }
        return off.isUnfinished
            ? String(localized: "Start it again and your program ends \(later), not \(sooner).")
            : String(localized: "Do it now and your program ends \(later), not \(sooner).")
    }

    static func pickUp(_ off: TimeOff) -> String { String(localized: "Pick up at week \(off.week)") }

    static func goOn(_ off: TimeOff) -> String {
        off.now.map { String(localized: "Go on to week \($0)") } ?? String(localized: "Finish the program here")
    }

    static func pickedUp(_ off: TimeOff) -> String { String(localized: "Week \(off.week) starts today") }

    static func wentOn(_ off: TimeOff) -> String {
        off.now.map { String(localized: "On to week \($0)") } ?? String(localized: "Program finished")
    }

    /// The day stays on one line with its month.
    private static func day(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide).day()).replacing(" ", with: "\u{A0}")
    }
}
