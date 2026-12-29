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

    /// The week after a long break: two sets of each lift.
    private var isEasy: Bool { program.calendar?.isEasy(week: week) == true }

    var deload: PlanDeload? {
        isEasy ? nil : program.current.flatMap { PlanWeek.deload(in: $0.plan, week: week) }
    }

    var eyebrow: String {
        let isToday = day.weekday != nil && isActive && Calendar.current.isDateInToday(date)
        let when = isToday ? String(localized: "Today") : day.weekday?.name
        let weeks = program.calendar?.weeks ?? program.current?.plan.weeks ?? week
        return Self.eyebrow(when, week: week, of: weeks, isEasy ? .easy : deload != nil ? .deload : .usual)
    }

    enum WeekKind { case usual, easy, deload }

    /// "Today · week 4 of 6", "Wednesday · easy week", "Week 4 of 6 · deload" on any days.
    static func eyebrow(_ when: String?, week: Int, of weeks: Int, _ kind: WeekKind) -> String {
        let place =
            kind == .easy
            ? String(localized: "easy week")
            : String(localized: "week \(week) of \(max(weeks, week))")
                + (kind == .deload ? String(localized: " · deload") : "")
        return when.map { "\($0) · \(place)" } ?? place.prefix(1).uppercased() + place.dropFirst()
    }

    var overrides: [SessionOverride] {
        program.overrides(week: week, dayKey: day.dayKey)
    }

    /// What the overrides and the version are now: when it changes, the day
    /// is worked out again.
    var resolveKey: [String] {
        overrides.map(\.id) + ["v\(program.current?.number ?? 0)", "\(isActive)"]
    }

    /// Works the day out once per change, so `body` only reads: this week's
    /// exercises as the workout would open them, and each override's line
    /// with its AI's name and reason. A week gone by shows the plan as written.
    func resolve() {
        let overrides = overrides
        let book = ProgramBook(context: context)
        let ahead = isActive && self.week >= (currentWeek ?? 1)
        let isChanged = ahead && !overrides.isEmpty
        let week = DayWeek(
            day: book.ramped(day, in: program, week: self.week), deload: deload, changes: overrides.flatMap(\.changes),
            opening: ahead ? book.opening([day], in: program, week: self.week)[day.dayKey]?.day : nil,
            before: isChanged
                ? book.beforeChanges().opening([day], in: program, week: self.week)[day.dayKey]?.day : nil,
            days: program.current?.plan.days ?? [], gym: Profile(context: context).gym)
        let lines = overrides.map { override in
            let proposal = override.proposalID.flatMap(proposal(id:))
            return DayChangesCard.Line(
                id: override.id,
                author: proposal?.authorName,
                summary: Self.summary(of: override.changes, in: day, days: program.current?.plan.days ?? []),
                reason: proposal?.reason)
        }
        resolved = Resolved(week: week, lines: lines, plates: plates(for: week.running.first?.shown))
    }

    /// Each side's plates for a lift on a straight bar at a weight known now.
    private func plates(for lift: Prescription?) -> [WeightPlate]? {
        guard let lift, case .load(let pounds) = lift.target,
            case .bar(let plates) = LiftLoad(
                Catalog.exercise(lift.exerciseID), loadLb: pounds, gym: WorkoutLog(context: context).gym)
        else { return nil }
        return plates.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) }
    }

    /// "Lighter day" for a whole-day change, "Rest day", "Moved to Fri, Dec
    /// 11"; else the change log's words, "Pull-Up → Lat Pulldown".
    static func summary(of changes: [AdjustOp], in day: ProgramDay, days: [ProgramDay] = []) -> String {
        DatedChange.summary(of: changes, in: day, days: days)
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
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    // MARK: Doing it

    func perform(_ action: DaySlotMenu.Action, on row: DayWeek.Row) {
        switch action {
        case .edit: editing = row
        case .swap: swapping = row
        case .skip: change(thisWeek: [.skipExercise(slotKey: row.id)])
        case .ask:
            asking = .exercise(date: date, dayKey: day.dayKey, programID: program.id, exerciseID: row.shown.exerciseID)
        case .history: onRoute(.exercise(id: row.shown.exerciseID))
        }
    }

    /// The lift as this week has it over what the program says. One that is only here this week has no program to change.
    func edit(_ row: DayWeek.Row) -> SlotEdit {
        guard !row.swapped, let planned = program.current?.plan.prescription(row.id) else {
            return SlotEdit(row.shown, week: .init(shown: row.shown, isInProgram: false))
        }
        return SlotEdit(planned, week: canChangeThisWeek ? .init(shown: row.shown) : nil)
    }

    func save(_ edit: SlotEdit, _ howLong: HowLong) {
        switch howLong {
        case .once: change(thisWeek: edit.thisWeek ?? [])
        case .fromNowOn:
            guard let updated = edit.fromNowOn else { return }
            change(thisWeek: edit.withFromNowOn) { $0.update(updated) }
        }
    }

    /// Asks how long the new exercise stays, when it can be either.
    func askAboutSwap() {
        guard let swap else { return }
        let isInProgram = program.current?.plan.prescription(swap.row.id) != nil
        guard canChangeThisWeek, isInProgram else { return finishSwap(isInProgram ? .fromNowOn : .once) }
        asksHowLong = true
    }

    func finishSwap(_ howLong: HowLong) {
        guard let swap else { return }
        self.swap = nil
        switch howLong {
        case .once: change(thisWeek: [.swapExercise(slotKey: swap.row.id, exerciseID: swap.exercise.id)])
        case .fromNowOn: change { $0.swap(swap.row.id, to: swap.exercise) }
        }
    }

    /// Changes this week's workout, the program from this week on, or both; the toast undoes it all.
    func change(thisWeek changes: [AdjustOp] = [], program edit: ((PlanDraft) -> Void)? = nil) {
        let book = ProgramBook(context: context)
        let (version, override) = Motion.animate(.layout) {
            (
                edit.flatMap { saveVersion($0, in: book) },
                changes.isEmpty ? nil : book.changeThisWeek(changes, day: day, in: program)
            )
        }
        let entries = [
            override.flatMap { book.entry(adding: $0) }, version.flatMap { book.entry(creating: $0, of: program) },
        ].compactMap(\.self)
        guard !entries.isEmpty else { return }
        let text =
            version.map { String(localized: "Saved as version \($0.number)") }
            ?? String(localized: "Changed for week \(week) only")
        toast = .undo(text) { [context] in
            let book = ProgramBook(context: context)
            Motion.animate(.layout) { for entry in entries { book.undo(entry) } }
        }
    }

    /// Saves one edit as the next version from this week on.
    private func saveVersion(_ edit: (PlanDraft) -> Void, in book: ProgramBook) -> ProgramVersion? {
        guard let plan = program.current?.plan else { return nil }
        let from = max(week, currentWeek ?? 1)
        let draft = PlanDraft(
            plan: plan, original: plan, fromWeek: from, experience: .intermediate,
            startingLoad: { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb })
        edit(draft)
        return book.save(draft.plan, to: program, fromWeek: from)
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
