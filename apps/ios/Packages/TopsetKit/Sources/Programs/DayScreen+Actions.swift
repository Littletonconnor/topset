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

    var dayWeek: DayWeek {
        DayWeek(
            day: day, deload: deload, changes: overrides.flatMap(\.changes),
            startingLoad: { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb })
    }

    /// Each override as the card shows it: who made it, what it does, and why.
    var changeLines: [DayChangesCard.Line] {
        overrides.map { override in
            let proposal = override.proposalID.flatMap(proposal(id:))
            return DayChangesCard.Line(
                id: override.id,
                author: proposal?.authorName,
                summary: ProgramBook.summary(of: override.changes, in: day),
                reason: proposal?.reason)
        }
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
        guard let override = withAnimation(.snappy, { book.changeThisWeek(changes, day: day, in: program) }),
            let entry = book.entry(adding: override)
        else { return }
        toast = UndoToast.Message(
            text: String(localized: "Week \(override.week) only."),
            redo: { [context] in withAnimation(.snappy) { ProgramBook(context: context).undo(entry) } },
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
        guard let version = withAnimation(.snappy, { book.save(draft.plan, to: program, fromWeek: from) }),
            let entry = book.entry(creating: version, of: program)
        else { return }
        toast = UndoToast.Message(
            text: String(localized: "Saved as version \(version.number)."),
            redo: { [context] in withAnimation(.snappy) { ProgramBook(context: context).undo(entry) } },
            actionTitle: String(localized: "Undo"))
    }

    func undo(_ line: DayChangesCard.Line) {
        let book = ProgramBook(context: context)
        guard let override = overrides.first(where: { $0.id == line.id }), let entry = book.entry(adding: override)
        else { return }
        withAnimation(.snappy) { book.undo(entry) }
    }

    func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onRoute(.connectAI)
    }

    /// The sheets the day's actions open, over the page.
    func editSheets(_ page: some View) -> some View {
        page
            .sheet(item: $adjusting) { prescription in
                WeekAdjustSheet(prescription: prescription, week: week) { changeThisWeek($0) }
            }
            .sheet(item: $editing) { prescription in
                SlotEditorSheet(prescription: prescription, dayName: day.name) { updated in
                    saveForProgram { $0.update(updated) }
                }
            }
            .sheet(item: $swapping) { request in
                ExerciseChooser(
                    mode: .swap(replacing: request.prescription),
                    suggestions: Catalog.alternatives(to: request.prescription.exerciseID)
                ) { picked in
                    if let exercise = picked.first { swap(request, to: exercise) }
                }
            }
            .sheet(item: $asking, onDismiss: openConnectIfAsked) { topic in
                AskAISheet(topic: topic) {
                    connectAfterAsk = true
                    asking = nil
                }
            }
    }
}
