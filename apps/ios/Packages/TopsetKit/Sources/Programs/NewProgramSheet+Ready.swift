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
            input: ReadyProgram.Input(athlete: athletes.first), shownID: finder.ready?.program.id, onPick: change)
    }

    @ViewBuilder
    func readyScreen(_ draft: PlanDraft) -> some View {
        if let ready = finder.ready, let input = finder.input {
            ReadyProgramScreen(
                ready: ready, draft: draft, input: input, after: finder.after,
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

    /// The first question answered. The second waits only when the lifter's
    /// days aren't known and the program doesn't set them.
    func answer(_ want: ReadyPrograms.Want) {
        if finder.needsDays(want, athlete: athletes.first) {
            path.append(.whereAndHowOften(want))
        } else {
            find(want)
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
            if path.last == .readyLibrary {
                path.removeLast()
            } else if start == .readyMade, path.isEmpty {
                path.append(.ready)
            }
        }
    }

    /// See other programs: the shelves, which are the first page when the sheet opened on them.
    func showOthers() {
        if start == .readyMade { path.removeAll() } else { path.append(.readyLibrary) }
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
    func draftReady() async {
        guard let ready = finder.ready else { return }
        let typed = draft?.plan.maxes ?? [:]
        let kept = ready.plan.percentLifts.reduce(ready.plan) { plan, lift in
            typed[lift].map { plan.settingMax($0, of: lift) } ?? plan
        }
        let plan = kept.percentLifts.isEmpty ? kept : await kept.fillingMaxes(in: context.container)
        // Another program may have been picked while the log was read.
        guard finder.ready == ready else { return }
        draft = newDraft(plan)
        Diagnostics.note("ready-made program shown", area: "programs", ["days": .int(plan.days.count)])
    }

    func newDraft(_ plan: ProgramSpec) -> PlanDraft {
        PlanDraft(
            plan: plan, original: nil, experience: athletes.first?.experience ?? .intermediate,
            startingLoad: startingLoad)
    }
}
