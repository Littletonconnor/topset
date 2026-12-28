import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The ready-made programs: from an answer, or a tap on a shelf, to the program's page.
extension NewProgramSheet {
    var shelves: some View {
        ReadyLibraryScreen(
            input: ReadyProgram.Input(athlete: athletes.first), shownID: finder.ready?.program.id, onPick: pick)
    }

    @ViewBuilder
    func readyScreen(_ draft: PlanDraft) -> some View {
        if let ready = finder.ready, let input = finder.input {
            ReadyProgramScreen(
                ready: ready, draft: draft, input: input, after: finder.after, when: when(draft),
                onDay: { path.append(.readyDay($0)) }, onAdjust: { path.append(.readyAdjust) },
                onOthers: showOthers, onStart: save
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { path.append(.week) }
                }
            }
        }
    }

    /// The first question answered. How long they have lifted comes next, once
    /// ever; where and how many days only when the lifter's days aren't known
    /// and the program doesn't set them.
    func answer(_ want: ReadyPrograms.Want) {
        if athletes.first?.basicsAnswered == false {
            path.append(.experience(.want(want)))
        } else if finder.needsDays(want, athlete: athletes.first) {
            path.append(.whereAndHowOften(want))
        } else {
            find(want)
        }
    }

    /// A program tapped on a shelf, after how long they have lifted when that isn't known.
    func pick(_ program: ReadyPrograms.Program) {
        if athletes.first?.basicsAnswered == false {
            path.append(.experience(.program(program.id)))
        } else {
            change(to: program)
        }
    }

    /// How long they have lifted, answered: with what they picked, that is all
    /// About you asks, so Today stops asking.
    func answer(_ experience: Experience, to asked: Asked) {
        let program: ReadyPrograms.Program? =
            switch asked {
            case .want(let want): ReadyProgram.asked(want)
            case .program(let id): ReadyProgram.all.first { $0.id == id }
            }
        guard let program, let athlete = athletes.first else { return }
        Profile(context: context).answer(goal: program.goal, experience: experience, for: athlete)
        switch asked {
        case .want(let want): answer(want)
        case .program: change(to: program)
        }
    }

    func find(_ want: ReadyPrograms.Want, days: Int? = nil) {
        Task {
            guard await finder.find(want, days: days, athlete: athletes.first) else { return }
            await draftReady()
            path.append(.ready)
        }
    }

    /// Another program picked from the library takes this one's place.
    func change(to program: ReadyPrograms.Program) {
        Task {
            guard await finder.change(to: program, athlete: athletes.first) else { return }
            await draftReady()
            // Back may have been tapped while it was fitted.
            if path.last == .readyLibrary, path.contains(.ready) {
                path.removeLast()
            } else if path.last == .readyLibrary || path.last == .experience(.program(program.id))
                || (start == .readyMade && path.isEmpty)
            {
                path.append(.ready)
            }
        }
    }

    /// See other programs: back to the shelves when they led here, else on to them.
    func showOthers() {
        if start == .readyMade {
            path.removeAll()
        } else if let shelves = path.firstIndex(of: .readyLibrary) {
            path.removeSubrange((shelves + 1)...)
        } else {
            path.append(.readyLibrary)
        }
    }

    /// Muscles to bring up fit the program again; a new length only moves the deload.
    func adjust(_ block: BlockChoices) {
        draft?.plan.weeks = block.weeks
        if let program = finder.ready?.program {
            draft?.plan.deload = PlanDeload(weeks: ReadyProgram.lighterWeeks(block.weeks, of: program))
        }
        Task.immediate {
            guard await finder.adjust(block), finder.ready?.plan.focus != draft?.plan.focus else { return }
            await draftReady()
        }
    }

    /// The plan with the maxes the lifter's own log knows, or the ones they typed before changing it.
    func draftReady(_ refitted: ProgramSpec? = nil) async {
        guard let ready = finder.ready else { return }
        let base = refitted ?? ready.plan
        let typed = draft?.plan.maxes ?? [:]
        let kept = base.percentLifts.reduce(base) { plan, lift in
            typed[lift].map { plan.settingMax($0, of: lift) } ?? plan
        }
        let plan = kept.percentLifts.isEmpty ? kept : await kept.fillingMaxes(in: context.container)
        // Another program may have been picked while the log was read.
        guard finder.ready == ready else { return }
        draft = newDraft(finder.laidOut(plan, draft?.plan.schedule ?? .setDays))
        Diagnostics.note("ready-made program shown", area: "programs", ["days": .int(plan.days.count)])
    }

    /// What the page's choices of days and start date do.
    private func when(_ draft: PlanDraft) -> ReadyWhenSection {
        let plan = draft.plan
        return ReadyWhenSection(
            plan: plan, picksDays: finder.picksDays, weekdays: finder.pending ?? draft.weekdays,
            dayCounts: finder.dayCounts(with: plan), note: finder.daysNeeded(for: plan),
            isUnsettled: finder.pending != nil, startOn: finder.startOn(plan.days),
            onSchedule: { schedule in
                finder.dropPending()
                draft.plan = finder.laidOut(draft.plan, schedule)
            },
            onWeekdays: { weekdays in train { await finder.train(on: weekdays, from: $0) } },
            onCount: { count in train { await finder.train(days: count, from: $0) } },
            onStart: { date in
                finder.picked = date
                draft.plan = finder.laidOut(draft.plan, draft.plan.schedule)
            })
    }

    /// Puts the plan on other days: at once when it has as many, and off the main actor when it is fitted again.
    private func train(_ change: @escaping (ProgramSpec) async -> ProgramSpec?) {
        Task.immediate {
            guard let before = draft?.plan, let plan = await change(before) else { return }
            if plan.days.count == before.days.count {
                draft?.plan = finder.laidOut(plan, before.schedule)
            } else {
                await draftReady(plan)
            }
        }
    }

    func newDraft(_ plan: ProgramSpec) -> PlanDraft {
        PlanDraft(
            plan: plan, original: nil, experience: athletes.first?.experience ?? .intermediate,
            startingLoad: startingLoad)
    }
}
