import Contracts
import Foundation
import Training

/// The fix in words: the row that shows it, the buttons that answer it, what
/// it did once taken, and what was looked at and is fine.
extension CoachText {
    /// "Incline Dumbbell Bench Press" and "4 × 8–12 @ 8–9 · Friday, +10 min".
    public static func fix(_ advice: CoachAdvice) -> (title: String, detail: String) {
        let fix = advice.fix
        let lift = fix.replaced.map(Catalog.name) ?? lift(advice.answer)
        switch fix.step {
        case .swap(let id):
            return (Catalog.name(id), String(localized: "In place of \(lift) · \(when(fix))"))
        case .addLift(let prescription):
            return (Catalog.name(prescription.exerciseID), "\(PlanText.work(prescription)) · \(when(fix))")
        case .addSets(let count):
            return (String(localized: "\(sets(count)) more a week"), when(fix))
        case .pushHarder:
            return (
                String(localized: "Stop with 1–2 reps left"),
                String(localized: "On every \(muscle(advice.answer)) lift, from your next workout")
            )
        case .restLonger(let seconds):
            return (
                String(localized: "Rest \(PlanText.rest(seconds)) between sets"),
                String(localized: "Your lungs are ready before your muscles are")
            )
        case .lighterWeek:
            return (
                String(localized: "Make next week lighter"),
                String(localized: "Up to 3 fewer sets a lift, lighter weights")
            )
        case .sleepEarlier(let bedtime): return (inBed(bedtime), earlier(bedtime))
        case .fewerLegSets(let count):
            let days = fix.days.map(\.name).formatted(.list(type: .and))
            return (
                String(localized: "\(sets(count)) of each leg lift"), String(localized: "Same weights, on \(days)")
            )
        }
    }

    /// The button that makes the change.
    public static func button(_ advice: CoachAdvice) -> String {
        switch advice.fix.step {
        case .swap: return String(localized: "Swap it")
        case .addLift:
            guard advice.fix.days.count == 1, let day = advice.fix.days.first else {
                return String(localized: "Add to both days")
            }
            return String(localized: "Add to \(day.name)")
        case .addSets(let count): return String(localized: "Add \(sets(count))")
        case .pushHarder: return String(localized: "Change my \(muscle(advice.answer)) sets")
        case .restLonger:
            return advice.fix.changes.isEmpty ? String(localized: "Got it") : String(localized: "Rest longer")
        case .lighterWeek: return String(localized: "Make it lighter")
        case .sleepEarlier(let bedtime): return String(localized: "Remind me at \(clock(bedtime.reminder))")
        case .fewerLegSets: return String(localized: "Change my leg days")
        }
    }

    /// The fix as a week's one big line: "2 more sets for shoulders", or the answer's title where that says what to do.
    public static func step(_ advice: CoachAdvice) -> String {
        guard case .addSets(let count) = advice.fix.step else { return title(advice.answer) }
        return count == 1
            ? String(localized: "1 more set for \(muscle(advice.answer))")
            : String(localized: "\(count) more sets for \(muscle(advice.answer))")
    }

    /// The other answer.
    public static func decline(_ answer: CoachAnswer) -> String {
        switch answer.kind {
        case .limit: String(localized: "Keep \(lift(answer))")
        case .missed, .gap, .stoppingEarly, .shortRest, .shortSleep, .moreCardio, .tired, .moreSets, .newLift:
            String(localized: "Not now")
        }
    }

    /// What the fix did, and the set that will show it worked: "Added to
    /// Upper B", "Look for 195 × 7 on Barbell Bench Press by January 3".
    public static func done(_ taken: CoachMemory.Taken) -> (title: String, detail: String?) {
        let advice = taken.advice
        let title =
            switch advice.fix.step {
            case .swap(let id): String(localized: "\(Catalog.name(id)) is in")
            case .addLift(let prescription):
                advice.fix.days.count == 1
                    ? String(localized: "Added to \(advice.fix.days.first?.name ?? "")")
                    : String(localized: "\(Catalog.name(prescription.exerciseID)) added to both days")
            case .addSets(let count): String(localized: "\(sets(count)) added")
            case .pushHarder: String(localized: "Stop with 1–2 reps left")
            case .restLonger(let seconds): String(localized: "Rest \(PlanText.rest(seconds)) between sets")
            case .lighterWeek: String(localized: "Next week runs lighter")
            case .sleepEarlier: fix(advice).title
            case .fewerLegSets(let count): String(localized: "\(sets(count)) of each leg lift")
            }
        guard let proof = advice.proof else { return (title, nil) }
        let by = taken.at.addingTimeInterval(Double(CoachAdvice.proofWeeks * 7) * 86_400)
        let day = by.formatted(.dateTime.month(.wide).day())
        return (title, String(localized: "Look for \(set(proof)) on \(lift(advice.answer)) by \(day)"))
    }

    /// The picture's caption: "6 sets a week now." and what most lifters grow on.
    public static func setsNow(_ answer: CoachAnswer) -> (now: String, aim: String)? {
        guard answer.kind == .moreSets, let group = answer.group, let from = answer.from else { return nil }
        let range = PlanVolume.range(for: group)
        let now =
            from == 1
            ? String(localized: "1 set a week now.")
            : String(localized: "\(HouseText.sets(from)) sets a week now.")
        return from < range.lowerBound
            ? (now, String(localized: "Most people grow best on \(HouseText.sets(range.lowerBound)) or more."))
            : (now, String(localized: "You have room up to \(HouseText.sets(range.upperBound))."))
    }

    /// "1 set", "4 sets".
    private static func sets(_ count: Int) -> String {
        count == 1 ? String(localized: "1 set") : String(localized: "\(count) sets")
    }

    /// "Friday, +10 min", "Tuesday and Friday", or the days' names in a program on any days.
    static func when(_ fix: CoachFix) -> String {
        let names = fix.days.map { $0.weekday?.name ?? $0.name }
        let days = names.formatted(.list(type: .and))
        return fix.minutes > 0 ? String(localized: "\(days), +\(fix.minutes) min") : days
    }
}
