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

    var actions: PinnedActions {
        PinnedActions(
            route: onRoute,
            remove: { id in edit(items.filter { $0.id != id }) },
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
        readMaxDay()
        readTimeOff()
        await readChanges()
        checkIn = await due
        // Back from a break, an empty last week can wait.
        if case .back = today { checkIn = nil }
        if timeOff.ask != nil { checkIn = nil }
        sore = SoreLift.due(at: now)
        reminderAsk = practice == nil && restoredSoFar == nil ? await ReminderNotes.ask(in: context, now: now) : nil
        openToday()
        grow()
        // The numbers may have moved with the same news and the same charts.
        arrangeProgress()
        if !built {
            Diagnostics.note(
                "today shown", area: "home", ["ms": .double(opened.total), "workouts": .int(recent.count)])
            pageTimer?.todayReady()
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

    /// What needs the lifter's answer: signing in again, the one thing Topset asks now, and any AI's drafts.
    /// What friends ask comes after them.
    var waiting: [WaitingItem] {
        var items = [
            needsSignIn ? WaitingItem.signIn(name: athletes.first?.displayName ?? "") { onRoute(.signIn) } : nil, asked,
        ].compactMap(\.self)
        for draft in proposals where draft.isPending(now: now) {
            items.append(.draft(draft) { onRoute(.review(proposalID: draft.id)) })
        }
        return items
    }

    /// Topset asks one thing at a time; the next one shows once this is answered. What a day that is about to
    /// pass turns on comes first, and every change to the program sits behind how the week went.
    private var asked: WaitingItem? {
        // Back from time off, Today's own card is asking.
        guard timeOff.ask == nil else { return nil }
        if let maxDayItem { return maxDayItem }
        if let missed, running.isEmpty {
            return .missed(missed, fix: { fix(missed, missed.best) }, choices: { sheet = .missed(missed) })
        }
        if let legs, running.isEmpty {
            return .legs(legs, fix: { fix(legs, legs.best) }, choices: { sheet = .legs(legs) })
        }
        if let sore {
            let open = { onRoute(.wayBack(exerciseID: sore.id)) }
            return .sore(sore, notYet: { SoreLift.notYet(sore.id) }, open: open)
        }
        if let checkIn { return .week(checkIn) { onRoute(.week(checkIn)) } }
        if let reminderAsk, athletes.first?.preferences?.notifyReminder == false {
            return .reminder(reminderAsk) { onRoute(.remindMe) }
        }
        return nil
    }

    /// The AI stack's three newest findings, and the ones the lifter pinned,
    /// leaving out one just cleared while its Undo shows.
    func sortInsights() {
        let shown = insights.filter { $0.id != clearing.id }
        stacked = Array(shown.filter { $0.isStacked(at: now) }.prefix(3))
        pinned = Dictionary(shown.filter(\.pinned).map { ($0.id, $0) }) { first, _ in first }
        arrangeProgress()
    }

    /// Until the lifter edits Pinned, each chart joins it once it has something to show.
    func grow() {
        guard layouts.first?.editedAt == nil else { return }
        let next = HomeStarter.grown(
            items, experience: athletes.first?.experience ?? .intermediate, workouts: data.workouts, facts: data.facts)
        guard next != items else { return }
        board.save(items: next, byLifter: false)
        items = next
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
