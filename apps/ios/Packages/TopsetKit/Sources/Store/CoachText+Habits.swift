import Contracts
import Foundation
import Training

/// The answers about sleep and cardio in words, and a week to change nothing.
/// They say two things happened together, never that one caused the other.
extension CoachText {
    /// "Back Squat is stuck at 250 × 5, and you’ve slept an hour less for 2 weeks."
    static func shortSleep(_ answer: CoachAnswer, _ proof: WeekProof?) -> String {
        let slept = missing(answer.from ?? 0, usual: proof?.sleep?.usual)
        if answer.exerciseId != nil {
            return String(localized: "\(lift(answer)) is stuck at \(set(answer.set)), and you’ve \(slept) for 2 weeks.")
        }
        return proof?.isLosing == true
            ? String(localized: "You’ve \(slept) for 2 weeks. Sleep helps you keep muscle while you lose weight.")
            : String(localized: "The same weights feel harder, and you’ve \(slept) for 2 weeks.")
    }

    /// "slept an hour less", or "slept under 6 hours a night" when the usual is short too or isn't known.
    private static func missing(_ minutes: Double, usual: Double?) -> String {
        guard let usual, usual - minutes >= CoachSleep.underUsual else {
            return String(localized: "slept under 6 hours a night")
        }
        let less = usual - minutes
        return less < 75 ? String(localized: "slept an hour less") : String(localized: "slept \(hours(less)) less")
    }

    /// "Back Squat is stuck at 250 × 5, and your runs went from 12 miles a week to 21."
    static func moreCardio(_ answer: CoachAnswer, _ proof: WeekProof?) -> String {
        let measure = proof?.measure ?? .metres
        let stuck = String(localized: "\(lift(answer)) is stuck at \(set(answer.set))")
        let (from, to) = (amount(answer.from ?? 0, measure), number(answer.to ?? 0, measure))
        return proof?.isRunning == false
            ? String(localized: "\(stuck), and your cardio went from \(from) a week to \(to).")
            : String(localized: "\(stuck), and your runs went from \(from) a week to \(to).")
    }

    /// The nights' caption: "5 h 50 m a night." and "Your usual is 7 hours."
    public static func nights(_ sleep: CoachSleep) -> (now: String, usual: String) {
        (
            String(localized: "\(hours(sleep.recent)) a night."),
            sleep.usual.map { String(localized: "Your usual is \(hours($0)).") }
                ?? String(localized: "Most adults do best on 7 hours or more.")
        )
    }

    // MARK: A week to change nothing

    public static var steadyTitle: String { String(localized: "Change nothing this week") }

    /// "Back Squat went up to 255 × 5".
    public static func steadyDetail(_ steady: CoachSteady) -> String {
        String(localized: "\(Catalog.name(steady.exerciseId)) went up to \(set(steady.set))")
    }

    /// The same with the sleep behind it: "You slept 7 hours a night, and Back Squat went up to 255 × 5."
    public static func steadyLead(_ steady: CoachSteady) -> String {
        guard let slept = steady.cleared.sleepMin else { return "\(steadyDetail(steady))." }
        return String(localized: "You slept \(hours(slept)) a night, and \(steadyDetail(steady)).")
    }

    // MARK: Times and amounts

    /// "In bed by 10:45 PM".
    static func inBed(_ bedtime: Bedtime) -> String { String(localized: "In bed by \(clock(bedtime.bed))") }

    /// "An hour earlier, up at 6:30 AM".
    static func earlier(_ bedtime: Bedtime) -> String {
        let by =
            switch bedtime.earlier {
            case 60: String(localized: "An hour earlier")
            case ..<60: String(localized: "\(bedtime.earlier) minutes earlier")
            default: String(localized: "\(hours(Double(bedtime.earlier))) earlier")
            }
        return String(localized: "\(by), up at \(clock(bedtime.wake))")
    }

    /// Minutes after midnight as the phone writes the time.
    static func clock(_ minutes: Int) -> String {
        let start = Calendar.current.startOfDay(for: .now)
        let time = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: start)
        return (time ?? start).formatted(date: .omitted, time: .shortened)
    }

    /// "7 hours", "5 h 50 m", to 5 minutes.
    static func hours(_ minutes: Double) -> String {
        let total = Int((minutes / 5).rounded()) * 5
        guard total >= 60 else { return String(localized: "\(total) minutes") }
        guard !total.isMultiple(of: 60) else {
            return total == 60 ? String(localized: "1 hour") : String(localized: "\(total / 60) hours")
        }
        return String(localized: "\(total / 60) h \(total % 60) m")
    }

    /// "12 miles", "19 km", "2 h 30 m".
    static func amount(_ amount: Double, _ measure: WeekProof.Measure) -> String {
        guard measure == .metres else { return hours(amount / 60) }
        let number = number(amount, measure)
        if RunUnit(.current) == .km { return "\(number) km" }
        return number == "1" ? String(localized: "1 mile") : String(localized: "\(number) miles")
    }

    /// What stands on a week's bar: "12", "2:30".
    public static func bar(_ amount: Double, _ measure: WeekProof.Measure) -> String {
        guard measure == .seconds else { return number(amount, measure) }
        let minutes = Int((amount / 60).rounded())
        return "\(minutes / 60):\(minutes % 60 < 10 ? "0" : "")\(minutes % 60)"
    }

    /// The same without its unit: "12", "9.5"; a time keeps its own.
    static func number(_ amount: Double, _ measure: WeekProof.Measure) -> String {
        guard measure == .metres else { return hours(amount / 60) }
        let value = amount / RunUnit(.current).metres
        return value.formatted(.number.precision(.fractionLength(0...(value < 10 ? 1 : 0))))
    }
}
