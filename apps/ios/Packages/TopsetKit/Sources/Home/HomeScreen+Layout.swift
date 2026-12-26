import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Home's sections: building the data, growing an untouched Home, and the
/// lifter's edits. Every edit writes to the phone at once through `HomeBoard`.
extension HomeScreen {
    var board: HomeBoard { HomeBoard(context: context) }

    var monthChallengeSize: MonthChallenge.Size { MonthChallenge.Size(rawValue: monthSize) ?? .challenging }

    private static func showsRecords(_ item: HomeItemRecord) -> Bool {
        guard case .widget(_, _, let widget) = item else { return false }
        return widget.type == .records && item.isPinned
    }

    /// A look back waiting to be opened, then what Topset noticed about other lifts.
    func found(size: MonthChallenge.Size? = nil) -> [HomeHighlight] {
        let firstMonth = HomeHighlight.firstMonth(data.firstMonth, opened: recapsOpened)
        let recap = firstMonth ?? HomeHighlight.recap(data.recaps, opened: recapsOpened)
        let said = firstMonth == nil ? nil : data.firstMonth?.best?.id
        return [recap].compactMap(\.self)
            + HomeHighlight.from(data, skipping: Set([said].compactMap(\.self)), size: size ?? monthChallengeSize)
    }

    /// Findings show while the AI that writes them is connected.
    private var findings: [HomeInsight] { connections.isEmpty ? [] : stacked }

    /// Works out the rows of Your progress, once each time the log, the pinned
    /// charts or the findings change.
    func arrangeProgress() {
        let numbers = ProgressItem.pinned(
            items, insights: pinned, data: data, scale: Wilks.Scale(sex: athletes.first?.sex))
        progressRows = ProgressItem.today(findings: findings, news: highlights, pinned: numbers)
        // A record a pinned Records chart shows isn't news on the same page.
        let recordsPinned = items.contains(where: Self.showsRecords)
        changes = ProgressItem.changes(
            findings: findings, news: highlights.filter { !(recordsPinned && $0.isRecord) })
    }

    /// Your progress on Today: three rows at most.
    var progress: some View {
        ProgressSection(items: progressRows, actions: progressActions, now: now) { showsProgress = true }
    }

    /// Everything behind See all.
    var progressScreen: ProgressScreen {
        ProgressScreen(
            changes: changes, actions: progressActions, now: now,
            pinned: PinnedSection(
                items: items, data: data, content: PinnedContent(pinned: pinned, handlers: handlers), actions: actions)
        )
    }

    private var progressActions: ProgressActions {
        ProgressActions(handlers: handlers, route: onRoute) { size in
            monthSize = size.rawValue
            highlights = found(size: size)
        }
    }

    var actions: PinnedActions {
        PinnedActions(
            route: onRoute,
            setGoal: { sheet = .goal },
            remove: { id in edit(items.filter { $0.id != id }) },
            shift: { id, step in
                edit(
                    HomeItemRecord.shift(
                        id, by: step, in: items, shown: PinnedSection.shown(items, pinned: pinned)))
            },
            edit: { sheet = .editPinned })
    }

    func edit(_ next: [HomeItemRecord]) {
        board.save(items: next, byLifter: true)
        items = next
    }

    /// Works out the widgets' data off the main actor, then lets an untouched Home grow.
    func rebuild() async {
        // Read side by side, off the main actor: Today shows once both are in.
        let container = context.container
        let date = now
        async let loaded = HomeData.load(from: container, now: date)
        // How the week went reads every lift's sessions.
        async let due = CheckInBuilder.due(in: container, at: date)
        data = await loaded
        week = WeekPlan(data: data)
        highlights = found()
        let interval = WeekDays(containing: now).interval
        let changes = activeProgram.map { program in
            let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
            return ProgramBook(context: context).datedChanges(in: program, from: now, to: nextWeek)
        }
        let snapshot = HomeSnapshot(
            program: activeProgram, thisWeek: recent.filter { interval.contains($0.startedAt) }, recent: recent,
            now: now, changes: changes ?? [], offers: offersFromLog)
        today = snapshot.today
        todayNote = snapshot.todayNote
        bar = FinishWeek.read(context, now: now)
        deload = WorkoutLog(context: context).earlyDeload(at: now)
        missed = restoredSoFar == nil ? await ProgramBook(context: context).missedDay(at: now) : nil
        // One change to the week at a time: a missed workout's comes first.
        legs = missed == nil && restoredSoFar == nil ? await ProgramBook(context: context).legsAfterRun(at: now) : nil
        checkIn = await due
        // Back from a break, an empty last week can wait.
        if case .back = today { checkIn = nil }
        bringUp = activeProgram.flatMap { BringUpRun.current(for: $0) }.flatMap { $0.isDone(at: now) ? $0 : nil }
        weight = WeightAsk.read(context, at: now)
        sore = SoreLift.due(at: now)
        reminderAsk = practice == nil && restoredSoFar == nil ? await ReminderNotes.ask(in: context, now: now) : nil
        openToday()
        grow()
        // The numbers may have moved with the same news and the same charts.
        arrangeProgress()
        if !built {
            Diagnostics.note(
                "today shown", area: "home", ["ms": .double(opened.total), "workouts": .int(recent.count)])
        }
        built = true
    }

    /// A break to come back from, or a workout to do again. Neither while a
    /// returning lifter's workouts are still on their way back.
    private var offersFromLog: (layoff: Layoff?, again: NextAgain?) {
        guard restoredSoFar == nil else { return (nil, nil) }
        if let activeProgram { return (ProgramBook(context: context).layoff(of: activeProgram, at: now), nil) }
        return (nil, WorkoutLog(context: context).nextAgain(from: recent, for: athletes.first, at: now))
    }

    /// What needs the lifter's answer: how last week went or the one thing to fix after it, a lighter week after two
    /// stalls, and any AI's drafts. What friends ask comes after them.
    var waiting: [WaitingItem] {
        var items: [WaitingItem] = []
        // First: it is about today, and gone once its day has passed.
        if let missed, running.isEmpty {
            items.append(.missed(missed, fix: { fix(missed, missed.best) }, choices: { sheet = .missed(missed) }))
        }
        if let legs, running.isEmpty {
            items.append(.legs(legs, fix: { fix(legs, legs.best) }, choices: { sheet = .legs(legs) }))
        }
        if let checkIn, let advice = checkIn.advice {
            items.append(.coach(advice) { onRoute(.coach(checkIn)) })
        } else if let checkIn, let steady = checkIn.steady {
            items.append(.steady(steady) { onRoute(.coach(checkIn)) })
        } else if let checkIn {
            items.append(
                .week(checkIn) { onRoute(checkIn.asksWhatsNext ? .whatsNext(checkIn) : .week(checkIn.week)) })
        }
        // One thing to change at a time: the coach's answer already weighed a lighter week.
        if let deload, checkIn?.advice == nil { items.append(.lighterWeek(deload) { sheet = .lighterWeek(deload) }) }
        if let sore {
            items.append(
                .sore(sore, notYet: { SoreLift.notYet(sore.id) }) { onRoute(.wayBack(exerciseID: sore.id)) })
        }
        if let bringUp { items.append(.bringUp(bringUp) { onRoute(.bringUp(programID: bringUp.programID)) }) }
        if let maxSteps { items.append(.maxSteps(maxSteps) { onRoute(.maxSteps(maxSteps)) }) }
        // Only once nothing else asks to change the program.
        if let ownSets, maxSteps == nil, checkIn?.advice == nil, deload == nil, bringUp == nil {
            items.append(.ownSets(ownSets) { onRoute(.ownSets(ownSets)) })
        }
        if let reminderAsk, athletes.first?.preferences?.notifyReminder == false {
            items.append(.reminder(reminderAsk) { onRoute(.remindMe) })
        }
        if let weight { items.append(.weight(weight) { onRoute(.weight(isOff: weight.isOff)) }) }
        for draft in proposals where draft.isPending(now: now) {
            items.append(.draft(draft) { onRoute(.review(proposalID: draft.id)) })
        }
        return items
    }

    /// Makes next week lighter, or puts the offer away; its row leaves either way.
    func answer(_ offer: EarlyDeload, take: Bool) {
        if take {
            ProgramBook(context: context).takeDeload(offer)
        } else {
            WorkoutLog(context: context).answer(offer)
        }
        Motion.animate(.layout) { deload = nil }
    }

    /// The AI stack's three newest findings, and the ones the lifter pinned,
    /// leaving out one just cleared while its Undo shows.
    func sortInsights() {
        let shown = insights.filter { $0.id != clearing.id }
        stacked = Array(shown.filter { $0.isStacked(at: now) }.prefix(3))
        pinned = Dictionary(shown.filter(\.pinned).map { ($0.id, $0) }) { first, _ in first }
        arrangeProgress()
    }

    /// Until the lifter edits Pinned: the stage's starting charts at once,
    /// then every eligible chart while Home is still sparse, then one a day.
    func grow() {
        guard layouts.first?.editedAt == nil else { return }
        let experience = athletes.first?.experience ?? .intermediate
        let stage = HomeStarter.stage(experience: experience, workouts: data.workouts)
        var facts = data.facts
        facts.hasInsights = !insights.isEmpty
        let today = LocalDate.string(for: now)
        var next = HomeStarter.tidy(items)
        if next.isEmpty {
            next = HomeStarter.firstItems(stage: stage, facts: facts)
            if next.contains(where: { !Self.isAIStack($0) }) { autoAddedOn = today }
        }
        while let item = HomeStarter.next(after: next, stage: stage, facts: facts) {
            // Only what Pinned draws counts: the week has its own card, the AI stack sits in Your progress.
            let sparse = Self.units(next.filter(\.isPinned)) < Self.fullUnits
            guard Self.isAIStack(item) || sparse || autoAddedOn != today else { break }
            if Self.isAIStack(item) { next.insert(item, at: 0) } else { next.append(item) }
            if !Self.isAIStack(item) { autoAddedOn = today }
            if !sparse, !Self.isAIStack(item) { break }
        }
        guard next != items else { return }
        board.save(items: next, byLifter: false)
        items = next
    }

    /// Enough pinned for a full page: four small charts, or two medium ones.
    static let fullUnits = 4

    /// How much of Home items fill: a small chart is one, medium two, large four.
    static func units(_ items: [HomeItemRecord]) -> Int {
        items.reduce(0) { total, item in
            switch item.size {
            case .small: total + 1
            case .medium: total + 2
            case .large: total + 4
            }
        }
    }

    static func isAIStack(_ item: HomeItemRecord) -> Bool {
        if case .aiStack = item { return true }
        return false
    }
}

extension HomeScreen {
    /// The one quiet line while offline: Home reads the phone's own data, so
    /// nothing else changes and nothing spins.
    var offlineLine: some View {
        Label("Offline · everything saves on your phone", systemImage: "wifi.slash")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s1)
    }
}
