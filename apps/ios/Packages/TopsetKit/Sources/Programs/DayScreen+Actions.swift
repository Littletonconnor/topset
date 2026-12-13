import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// What a day can change and how: for this week's session only (an override,
/// no version) or from now on (the next version), each with Undo right away.
extension DayScreen {
    var isActive: Bool { program.status == .active }

    /// The calendar's week now, once the running program has started.
    var currentWeek: Int? {
        guard isActive, let calendar = program.calendar, calendar.hasStarted() else { return nil }
        return calendar.currentWeek()
    }

    /// Only this week's session can change for one week.
    var canChangeThisWeek: Bool { week == currentWeek }

    /// The day this week, at midnight here: its weekday, or today for an
    /// any-day session.
    var date: Date {
        guard let calendar = program.calendar, let weekday = day.weekday else { return .now }
        return calendar.date(week: week, weekday: weekday)
    }

    /// An AI can change a day that hasn't gone by yet.
    var canAsk: Bool {
        isActive && Calendar.current.startOfDay(for: date) >= Calendar.current.startOfDay(for: .now)
    }

    var dayTopic: AskTopic {
        .day(date: date, dayKey: day.dayKey, programID: program.id, dayName: day.name)
    }

    var deload: PlanDeload? {
        program.current.flatMap { PlanWeek.deload(in: $0.plan, week: week) }
    }

    /// "Wednesday · Week 4 · deload".
    var eyebrow: String {
        let weekday = day.weekday.map { "\($0.name) · " } ?? ""
        return "\(weekday)Week \(week)\(deload == nil ? "" : " · deload")"
    }

    var overrides: [SessionOverride] {
        program.overrides(week: week, dayKey: day.dayKey)
    }

    /// What the overrides and the version are now: when it changes, the day
    /// is worked out again.
    var resolveKey: [String] {
        overrides.map(\.id) + ["v\(program.current?.number ?? 0)"]
    }

    /// Works the day out once per change, so `body` only reads: this week's
    /// exercises (a ramping program's sets and RPE, swapped ones starting
    /// from their own history) and each
    /// override's line with its AI's name and reason.
    func resolve() {
        let overrides = overrides
        let stats: (String) -> Double? = { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb }
        let thisWeek = ProgramBook(context: context).ramped(day, in: program, week: self.week)
        let week = DayWeek(
            day: thisWeek, deload: deload, changes: overrides.flatMap(\.changes), startingLoad: stats)
        let lines = overrides.map { override in
            let proposal = override.proposalID.flatMap(proposal(id:))
            return DayChangesCard.Line(
                id: override.id,
                author: proposal?.authorName,
                summary: Self.summary(of: override.changes, in: day),
                reason: proposal?.reason)
        }
        resolved = Resolved(week: week, lines: lines)
    }

    /// "Lighter day" for a whole-day change, "Rest day", "Moved to Fri, Dec
    /// 11"; else the change log's words, "Pull-Up → Lat Pulldown".
    static func summary(of changes: [AdjustOp], in day: ProgramDay) -> String {
        var lighter = 0
        for change in changes {
            switch change {
            case .skipDay: return String(localized: "Rest day")
            case .moveDay(let to):
                let date = ProgramBook.date(from: to)
                let text = date?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? to
                return String(localized: "Moved to \(text)")
            case .scaleLoad(nil, let pct): lighter += pct < 0 ? 1 : -1
            case .changeSets(nil, let delta): lighter += delta < 0 ? 1 : -1
            default: return ProgramBook.summary(of: changes, in: day)
            }
        }
        if lighter == changes.count { return String(localized: "Lighter day") }
        if -lighter == changes.count { return String(localized: "Heavier day") }
        return ProgramBook.summary(of: changes, in: day)
    }

    /// "Weeks 4–8 · every Wednesday": what a change from now on touches.
    var fromNowOn: String? {
        guard isActive, let weeks = program.current?.plan.weeks else { return nil }
        let from = max(week, currentWeek ?? 1)
        let every = day.weekday.map { " · every \($0.name)" } ?? ""
        return PlanText.weeks(from: from, to: weeks) + every
    }

    private func proposal(id: String) -> Proposal? {
        var descriptor = FetchDescriptor<Proposal>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    // MARK: Doing it

    func runPending() {
        guard let pending else { return }
        self.pending = nil
        let row = pending.row
        switch pending.action {
        case .adjustThisWeek: adjusting = row.planned
        case .swapThisWeek: swapping = SwapRequest(prescription: row.planned, thisWeekOnly: true)
        case .skipThisWeek: changeThisWeek([.skipExercise(slotKey: row.id)])
        case .swapForProgram: swapping = SwapRequest(prescription: row.planned, thisWeekOnly: false)
        case .editForProgram: editing = program.current?.plan.prescription(row.id)
        case .ask:
            asking = .exercise(date: date, dayKey: day.dayKey, programID: program.id, exerciseID: row.shown.exerciseID)
        case .history: onRoute(.exercise(id: row.shown.exerciseID))
        }
    }

    func swap(_ request: SwapRequest, to exercise: CatalogExercise) {
        if request.thisWeekOnly {
            changeThisWeek([.swapExercise(slotKey: request.prescription.slotKey, exerciseID: exercise.id)])
        } else {
            saveForProgram { $0.swap(request.prescription.slotKey, to: exercise) }
        }
    }

    /// One week's session changes; the toast offers Undo.
    func changeThisWeek(_ changes: [AdjustOp]) {
        let book = ProgramBook(context: context)
        guard let override = Motion.animate(.layout, { book.changeThisWeek(changes, day: day, in: program) }),
            let entry = book.entry(adding: override)
        else { return }
        toast = UndoToast.Message(
            text: String(localized: "Week \(override.week) only."),
            redo: { [context] in Motion.animate(.layout) { ProgramBook(context: context).undo(entry) } },
            actionTitle: String(localized: "Undo"))
    }

    /// Saves one edit as the next version from this week on; the toast offers Undo.
    func saveForProgram(_ edit: (PlanDraft) -> Void) {
        guard let plan = program.current?.plan else { return }
        let from = max(week, currentWeek ?? 1)
        let draft = PlanDraft(
            plan: plan, original: plan, fromWeek: from, experience: .intermediate,
            startingLoad: { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb })
        edit(draft)
        let book = ProgramBook(context: context)
        guard let version = Motion.animate(.layout, { book.save(draft.plan, to: program, fromWeek: from) }),
            let entry = book.entry(creating: version, of: program)
        else { return }
        toast = UndoToast.Message(
            text: String(localized: "Saved as version \(version.number)."),
            redo: { [context] in Motion.animate(.layout) { ProgramBook(context: context).undo(entry) } },
            actionTitle: String(localized: "Undo"))
    }

    func undo(_ line: DayChangesCard.Line) {
        let book = ProgramBook(context: context)
        guard let override = overrides.first(where: { $0.id == line.id }),
            let entry = book.entry(adding: override)
        else { return }
        Motion.animate(.layout) { book.undo(entry) }
    }

    func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onRoute(.connectAI)
    }
}
