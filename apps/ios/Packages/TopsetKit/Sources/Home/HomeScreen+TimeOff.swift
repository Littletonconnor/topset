import Contracts
import DesignSystem
import Store
import SwiftUI

/// The question on Today after a missed week, and how often it was answered.
struct TimeOffAsk {
    var ask: TimeOff?
    /// One more for each answer and each Undo, so Today reads itself again.
    var answers = 0
}

/// Back after a week or so off: Today asks once where the program goes on
/// from, before it shows a workout, with Undo either way.
extension HomeScreen {
    func timeOffCard(_ timeOff: TimeOff) -> some View {
        let plan = activeProgram?.current?.plan
        return TimeOffCard(
            timeOff: timeOff, planned: plan?.days.count ?? 1, easy: Set(plan?.deload?.weeks ?? []),
            onPickUp: { pickUp(timeOff) }, onGoOn: { goOn(timeOff) })
    }

    /// Nothing to ask while a returning lifter's workouts are on their way back, or beside a max day's own card.
    func readTimeOff() {
        guard restoredSoFar == nil, maxDay?.today(at: now) == nil, let activeProgram else {
            timeOff.ask = nil
            return
        }
        timeOff.ask = ProgramBook(context: context).timeOff(of: activeProgram, at: now)
    }

    private func pickUp(_ timeOff: TimeOff) {
        guard let program = activeProgram else { return }
        answer(TimeOffText.pickedUp(timeOff)) {
            $0.pickUp(program, after: timeOff, on: now)
        } undo: {
            $0.undoPickUp(program, on: now)
        }
    }

    private func goOn(_ timeOff: TimeOff) {
        guard let program = activeProgram else { return }
        answer(TimeOffText.wentOn(timeOff)) {
            $0.goOn(program)
        } undo: {
            $0.undoGoOn()
        }
    }

    /// Writes the answer; what it saved reads Today again, workout and all.
    private func answer(
        _ done: String, _ write: (ProgramBook) -> Void, undo: @escaping @MainActor (ProgramBook) -> Void
    ) {
        write(ProgramBook(context: context))
        timeOff.answers += 1
        // One toast at a time: a finding still held by the last one is cleared for good.
        commitClearing()
        toast = .undo(done) {
            undo(ProgramBook(context: context))
            timeOff.answers += 1
        }
    }
}
