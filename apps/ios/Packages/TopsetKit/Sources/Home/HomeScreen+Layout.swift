import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// What Today shows, worked out from the log, and what needs the lifter's answer.
extension HomeScreen {
    /// Reads the week and today's workout off the main actor, then what to ask.
    func rebuild() async {
        var watch = Stopwatch()
        // The running program with all its versions, in one read: `activeProgram` below asks for each by itself.
        let running = Diagnostics.attempt { try context.fetch(ProgramQuery.active()) }
        let programMs = watch.lap()
        defer { withExtendedLifetime(running) {} }
        // Read side by side, off the main actor: Today shows once both are in.
        let container = context.container
        let date = now
        async let loaded = HomeData.load(from: container, now: date)
        // How the week went reads every lift's sessions.
        async let due = CheckInBuilder.due(in: container, at: date)
        // Reads every workout's start to find the usual one, so it goes on beside the others.
        let asks = practice == nil && restoredSoFar == nil
        let reminder = Task { asks ? await ReminderNotes.ask(in: context, now: date) : nil }
        data = await loaded
        let readMs = watch.lap()
        week = WeekPlan(data: data)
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
        readMaxDay()
        readTimeOff()
        let decidedMs = watch.lap()
        openToday()
        let openedMs = watch.lap()
        let isFirst = !built
        let shownMs = opened.total
        built = true
        if isFirst { pageTimer?.todayReady(shownMs) }
        // The workout and its Start are up. What Topset asks takes longer to work out, and comes in under them.
        await readChanges()
        let review = await due
        let usual = await reminder.value
        var isBack = timeOff.ask != nil
        if case .back = today { isBack = true }
        // Back from a break, an empty last week can wait.
        checkIn = isBack ? nil : review
        sore = SoreLift.due(at: now)
        reminderAsk = usual
        if isFirst {
            Diagnostics.note(
                "today shown", area: "home",
                [
                    "ms": .double(shownMs), "workouts": .int(recent.count), "plan_ms": .double(programMs),
                    "read_ms": .double(readMs), "decided_ms": .double(decidedMs), "asked_ms": .double(watch.lap()),
                    "opened_ms": .double(openedMs),
                ])
        }
        showsFriends = true
    }

    /// A break to come back from, or a workout to do again. Neither while a
    /// returning lifter's workouts are still on their way back.
    private var offersFromLog: (layoff: Layoff?, again: NextAgain?) {
        guard restoredSoFar == nil else { return (nil, nil) }
        if let activeProgram { return (ProgramBook(context: context).layoff(of: activeProgram, at: now), nil) }
        return (nil, WorkoutLog(context: context).nextAgain(from: recent, for: athletes.first, at: now))
    }

    /// What needs the lifter's answer: signing in again, a version too old, the one thing Topset asks now, and any AI's drafts.
    /// What friends ask comes after them. Nothing hidden with ✕.
    var waiting: [WaitingItem] {
        let hidden = WaitingHidden(hiddenWaiting)
        var items = [
            needsSignIn ? WaitingItem.signIn(name: athletes.first?.displayName ?? "") { onRoute(.signIn) } : nil,
            FeatureSwitches.shared.needsUpdate ? WaitingItem.update { AppUpdate.url().map { openURL($0) } } : nil,
            asked(but: hidden),
        ].compactMap(\.self)
        for draft in proposals where draft.isPending(now: now) {
            items.append(.draft(draft) { onRoute(.review(proposalID: draft.id)) })
        }
        return items.filter { !hidden.has($0.id, for: $0.hiddenDays, at: now) }
    }

    /// ✕ on a card: it goes without an answer, with an Undo.
    func hide(_ item: WaitingItem) {
        Motion.animate(.layout) { hiddenWaiting = WaitingHidden(hiddenWaiting).adding(item.id).stored }
        toast = .undo(String(localized: "Card hidden")) {
            Motion.animate(.layout) { hiddenWaiting = WaitingHidden(hiddenWaiting).removing(item.id).stored }
        }
    }

    /// Topset asks one thing at a time; the next one shows once this is answered or hidden. What a day that is about to
    /// pass turns on comes first, and every change to the program sits behind how the week went.
    private func asked(but hidden: WaitingHidden) -> WaitingItem? {
        // Back from time off, Today's own card is asking.
        guard timeOff.ask == nil else { return nil }
        let questions = [maxDayItem, missedItem, legsItem, soreItem, weekItem, reminderItem]
        return questions.lazy.compactMap(\.self).first { !hidden.has($0.id, for: $0.hiddenDays, at: now) }
    }

    private var missedItem: WaitingItem? {
        guard let missed, running.isEmpty else { return nil }
        return .missed(missed, fix: { fix(missed, missed.best) }, choices: { sheet = .missed(missed) })
    }

    private var legsItem: WaitingItem? {
        guard let legs, running.isEmpty else { return nil }
        return .legs(legs, fix: { fix(legs, legs.best) }, choices: { sheet = .legs(legs) })
    }

    private var soreItem: WaitingItem? {
        sore.map { sore in
            .sore(sore, notYet: { SoreLift.notYet(sore.id) }, open: { onRoute(.wayBack(exerciseID: sore.id)) })
        }
    }

    private var weekItem: WaitingItem? {
        checkIn.map { checkIn in .week(checkIn) { onRoute(.week(checkIn)) } }
    }

    private var reminderItem: WaitingItem? {
        guard let reminderAsk, athletes.first?.preferences?.notifyReminder == false else { return nil }
        return .reminder(reminderAsk) { onRoute(.remindMe) }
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
