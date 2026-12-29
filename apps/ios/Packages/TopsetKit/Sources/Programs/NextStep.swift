import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// The week's last page in words and a picture: the one thing to do next week, why, and its answers. Nil answers have
/// no button.
struct NextStep: Equatable {
    var title: String
    var detail: String?
    var picture = HeaderPicture.land
    /// What it comes to, on the ground: the days it lands on, or the change itself.
    var ground: [GroundFigures.Figure] = []
    var yes: String?
    var no: String?
    /// The page with the proof and every choice.
    var why: String?

    /// The coach's fix for the one thing holding the lifter back.
    /// - Parameter days: the days that get more sets, when that is the fix.
    init(_ advice: CoachAdvice, proof: WeekProof?, days: [GroundFigures.Figure]) {
        let fix = CoachText.fix(advice)
        title = CoachText.step(advice)
        detail = CoachText.lead(advice.answer, proof: proof)
        picture = advice.pictured.map(HeaderPicture.lifter) ?? .land
        ground = days.isEmpty ? [.init(id: "fix", title: fix.title, detail: fix.detail)] : days
        yes = CoachText.button(advice)
        no = CoachText.decline(advice.answer)
        why = String(localized: "See why")
    }

    /// The week's question: new maxes, a lighter week, even sets again, the lifter's own number of sets, or a goal for
    /// body weight.
    init(_ change: WeekChange) {
        let words = WeekChangeText.card(change)
        title = words.title
        detail = words.detail
        picture = words.lift.map(HeaderPicture.lifter) ?? .land
        ground = [.init(id: "change", title: words.change, detail: words.changeDetail)]
        yes = words.yes
        switch change {
        case .lighter, .weight: no = words.other
        case .maxes, .evenSets, .ownSets: why = words.other
        }
    }

    init(_ item: CheckInHighlight, projected: GoalSet?) {
        let words = CheckInText.suggestion(item, projected: projected)
        title = words.title
        detail = words.detail
        picture = (item.exerciseId ?? item.group?.liftID).map(HeaderPicture.lifter) ?? .land
        yes = words.button
        no = String(localized: "Not now")
    }

    /// Nothing needs changing.
    init(_ week: WeeklyCheckIn) {
        let words = NextWeekWords(week)
        title = words.title
        detail = words.detail
        picture = .lifter(words.lift ?? WeekText.lift(week))
    }

    /// The fix just taken, and the set that will show it worked.
    init(_ taken: CoachMemory.Taken) {
        let words = CoachText.done(taken)
        title = words.title
        detail = words.detail
        picture = taken.advice.pictured.map(HeaderPicture.lifter) ?? .land
    }

    init(title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }
}

extension NextStep {
    /// The days a fix adds sets to: "Tuesday", "4 sets, was 3", with the lift's name when it isn't the one pictured.
    static func days(_ advice: CoachAdvice, in plan: ProgramSpec?) -> [GroundFigures.Figure] {
        guard case .addSets = advice.fix.step, let plan,
            let edited = Diagnostics.attempt({ try plan.applying(advice.fix.changes) })
        else { return [] }
        let before = Dictionary(
            plan.days.flatMap(\.prescriptions).map { ($0.slotKey, $0.sets) }, uniquingKeysWith: { first, _ in first })
        return edited.days.compactMap { day -> GroundFigures.Figure? in
            let more = day.prescriptions.first { slot in before[slot.slotKey].map { $0 < slot.sets } ?? false }
            guard let more, let was = before[more.slotKey] else { return nil }
            let sets = String(localized: "\(more.sets) sets, was \(was)")
            return GroundFigures.Figure(
                id: day.dayKey, title: day.weekday?.name ?? day.name,
                detail: more.exerciseID == advice.pictured ? sets : "\(Catalog.name(more.exerciseID))\n\(sets)",
                sets: .init(now: more.sets, before: was))
        }
    }
}
