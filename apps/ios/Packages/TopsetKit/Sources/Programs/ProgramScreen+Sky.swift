import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The top of the program's page: a pin for each week with a plate for each workout, and one line on where it is.
extension ProgramScreen {
    var light: TrailLight { TrailLight(at: skyTime ?? .now) }

    /// Finished, its lifts come first; a tap on a week shows that week's days.
    var showsDays: Bool { !isFinished || hasPickedWeek }

    func header(_ place: SkyPlace) -> some View {
        let weeks = weekPins
        let selected = showsDays ? pickedWeek.wrappedValue : nil
        let hasBest = !bestDays.isEmpty && (doneBests.contains { $0 > 0 })
        return SkyHeader(.plates(weeks.pins), place: place, light: light, opens: .tap(pick)) {
            SkyWords(eyebrow: program.name, title: words.title, detail: words.detail)
        } ground: {
            PlatePins.Names(
                weeks.pins, light: light, selected: selected.map { "\($0)" }, groups: weeks.groups(selected: selected),
                note: phases == nil ? Self.plateNote(isAhead: startsLater, hasBest: hasBest) : nil, onSelect: pick)
        }
    }

    private func pick(_ id: String) {
        guard let picked = Int(id) else { return }
        hasPickedWeek = true
        pickedWeek.wrappedValue = picked
    }

    /// What a plate stands for.
    static func plateNote(isAhead: Bool, hasBest: Bool) -> String {
        if isAhead { return String(localized: "A plate for each workout ahead.") }
        return hasBest
            ? String(localized: "A plate for each workout. Gold had a new best.")
            : String(localized: "A plate for each workout.")
    }

    /// The new bests on the page's pins, a number a week.
    private var doneBests: [Int] { phases?.parts.flatMap(\.best) ?? bestByWeek }

    private var weekPins: ProgramPins {
        if let phases, let own = phases.part(program) {
            return ProgramPins(
                phases.parts.flatMap { part in
                    (0..<part.weeks).map { week in
                        ProgramPins.Week(
                            done: part.done[week], best: part.best[week], planned: part.planned,
                            isEasy: part.easy.contains(week + 1))
                    }
                }, current: phases.current,
                ahead: phases.current ?? (startsLater ? own.before + 1 : resumeAt.map { own.before + $0 }),
                phases: phases.parts.map { .init(name: $0.name, weeks: $0.weeks) })
        }
        guard let plan = program.current?.plan else { return ProgramPins([], current: nil, ahead: nil) }
        return ProgramPins(
            (0..<plan.weeks).map { week in
                ProgramPins.Week(
                    done: doneByWeek.indices.contains(week) ? doneByWeek[week] : 0,
                    best: bestByWeek.indices.contains(week) ? bestByWeek[week] : 0, planned: plan.days.count,
                    isEasy: plan.deload?.weeks.contains(week + 1) == true
                        || program.calendar?.isEasy(week: week + 1) == true)
            }, current: currentWeek, ahead: currentWeek ?? (startsLater ? 1 : resumeAt))
    }

    /// The one line on where the program is, and what stands behind it.
    private var words: (title: String, detail: String?) {
        guard let plan = program.current?.plan, let calendar = program.calendar else { return (program.name, nil) }
        if startsLater, !isPhaseAhead {
            return (Self.starts(calendar.firstDay), Self.weeksAhead(plan, phases: phases))
        }
        if isEasyWeek { return (String(localized: "An easy week"), easyDetail(plan, calendar: calendar)) }
        if !program.isInUse, !isPhaseBehind { return over(calendar) }
        return (pictureTitle(calendar), pictureDetail(weekDetail(plan, calendar: calendar), calendar: calendar))
    }

    /// A program that is over: the lifts that went up, or the week it stopped in.
    private func over(_ calendar: ProgramCalendar) -> (title: String, detail: String?) {
        let detail = run.map { run in
            let last = calendar.lastDate(week: run.weeksRun)
            let to = program.endedAt.map { min($0, last) } ?? last
            return String(
                localized:
                    "\(run.done) of \(run.planned) workouts, \(DateRangeText.days(from: calendar.firstDay, to: to))")
        }
        guard isFinished else {
            return (run.map { String(localized: "Stopped in week \($0.weeksRun)") } ?? program.name, detail)
        }
        switch recap?.rows.count ?? 0 {
        case 0: return (String(localized: "Program done"), detail)
        case 1: return (String(localized: "1 lift up"), detail)
        case let count: return (String(localized: "\(count) lifts up"), detail)
        }
    }

    /// "Starts Monday", "Starts tomorrow", or "Starts Jan 4" from a week away.
    static func starts(_ first: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let days =
            calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: first))
            .day ?? 0
        switch days {
        case ...1: return String(localized: "Starts tomorrow")
        case 2..<7: return String(localized: "Starts \(first.formatted(.dateTime.weekday(.wide)))")
        default: return String(localized: "Starts \(first.formatted(.dateTime.month(.abbreviated).day()))")
        }
    }

    /// "4 workouts a week for 6 weeks", or "3 phases, 11 weeks".
    static func weeksAhead(_ plan: ProgramSpec, phases: ProgramPhases?) -> String {
        if let phases {
            let weeks = phases.parts.reduce(0) { $0 + $1.weeks }
            return String(localized: "\(phases.parts.count) phases, \(weeks) weeks")
        }
        let days = plan.days.count
        let workouts = days == 1 ? String(localized: "1 workout") : String(localized: "\(days) workouts")
        return plan.weeks == 1
            ? String(localized: "\(workouts) in 1 week")
            : String(localized: "\(workouts) a week for \(plan.weeks) weeks")
    }
}
