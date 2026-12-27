import Home
import Onboarding
import Programs
import Proposals
import Settings
import Store
import SwiftUI
import UIKit

/// Where each feature's routes lead: a tab, a sheet or the live workout.
extension AppTabs {
    func open(_ route: HomeRoute) {
        let log = WorkoutLog(context: context)
        switch route {
        case .startWorkout: workout = log.start()
        case .programs: selection = .programs
        case .startDay(let day, let size): workout = log.start(day, for: athlete, size: size)
        case .doAgain(let id, let size): workout = log.again(id, for: athlete, size: size)
        case .review(let id): sheet = .review(id)
        case .exercise(let id): sheet = .exercise(id)
        case .exerciseDay(let id, let day): sheet = .exerciseDay(id, day: day)
        case .connectHealth: connectHealth()
        case .connectAI: sheet = .connectAI
        case .practice: practice = PracticeStart(hasRace: false)
        case .addFriends: sheet = .addFriends
        case .importHistory: sheet = .importHistory
        case .gym: sheet = .gym
        case .report(let id): sheet = .report(id)
        case .history: selection = .history
        case .calendar:
            selection = .history
            calendarAsked = true
        case .trackRun: open(ProgramsRoute.trackRun)
        case .body: sheet = .body
        case .startAgain:
            let book = ProgramBook(context: context)
            if let program = book.activeProgram() { book.start(program, on: ProgramCalendar.nextMonday()) }
        case .week(let week): openWeek(week)
        case .coach(let review): sheet = .coach(review)
        case .whatsNext(let review): sheet = .whatsNext(review)
        case .bringUp(let id): sheet = .bringUp(id)
        case .maxDay: sheet = .maxDay
        case .startMaxDay: workout = MaxDayRun.current().map { log.startMaxDay($0) }
        case .weight: sheet = .weight
        case .wayBack(let id): sheet = .wayBack(id)
        case .ownSets(let find): sheet = .ownSets(find)
        case .maxSteps(let steps): sheet = .maxSteps(steps)
        case .recap(let period): sheet = .recap(period)
        case .firstMonth: sheet = .firstMonth
        case .remindMe: remindMe()
        case .newProgram(let start):
            selection = .programs
            switch start {
            case .forMe: programStart = .forMe
            case .ask: programStart = .ask
            }
        }
    }

    /// Reminders on, once iOS allows them; after an earlier no, only the Settings app can.
    private func remindMe() {
        Task {
            guard await !WorkoutReminders.turnOn(in: context, permissions: permissions),
                let url = URL(string: UIApplication.openNotificationSettingsURLString)
            else { return }
            await UIApplication.shared.open(url)
        }
    }

    func open(_ route: ProgramsRoute) {
        switch route {
        case .review(let id): sheet = .review(id)
        case .exercise(let id): sheet = .exercise(id)
        case .startDay(let day): workout = WorkoutLog(context: context).start(day, for: athlete)
        case .connectAI: sheet = .connectAI
        case .signIn: sheet = .signIn
        case .sendNow: sync.schedule(after: .zero)
        case .whatsNext(let review): sheet = .whatsNext(review)
        case .bringUp(let id): sheet = .bringUp(id)
        case .maxDay: sheet = .maxDay
        case .startWorkout: open(HomeRoute.startWorkout)
        case .startCardio(let kind): startCardio(kind)
        case .trackRun:
            // One run at a time: a run under way opens again.
            if runs.current != nil {
                runShown = true
            } else {
                let gate = RunHealthGate(permissions: permissions)
                runHealth = gate
                Task { await gate.check() }
                sheet = .cardio
            }
        }
    }

    func open(_ route: ProposalsRoute) {
        switch route {
        case .edit(let id): sheet = .editProposal(id)
        }
    }

    /// Opens what onboarding's last step picked: a program to find or build,
    /// Ask your AI, or a workout to log the first set in.
    func openHandoff() {
        guard let handoff else { return }
        self.handoff = nil
        switch handoff {
        case .buildForMe, .buildProgram:
            selection = .programs
            programStart = handoff == .buildForMe ? .forMe : .build
        case .askAI:
            selection = .programs
            programStart = .ask
        case .workout:
            open(HomeRoute.startWorkout)
        case .home:
            break
        }
    }
}
