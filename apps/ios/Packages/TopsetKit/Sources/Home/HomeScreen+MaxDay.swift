import DesignSystem
import Store
import SwiftUI

/// A max day on Today: its card on the day and the two before, and whether to move it.
extension HomeScreen {
    /// The workout's lifts, or the card that has the day in its place.
    @ViewBuilder var mainCard: some View {
        if let maxDay, let day = maxDay.today(at: now) {
            TitledSection("Train") {
                MaxDayCard(run: maxDay, today: day, now: now, onRoute: onRoute)
                    .zoomSource(HomeRoute.startMaxDay.zoomID)
            }
        } else if let ask = timeOff.ask {
            TitledSection("Train") { timeOffCard(ask) }
        } else {
            todayCard
        }
    }

    /// The sky keeps to the week: there is a workout running, or a card of its own has the day.
    var isSkyQuiet: Bool { !built || !running.isEmpty || maxDay?.today(at: now) != nil || timeOff.ask != nil }

    func readMaxDay() {
        maxDay = MaxDayRun.current(at: now)
        maxDayAsk = maxDay == nil ? nil : ProgramBook(context: context).maxDayAsk(at: now)
    }

    /// Changes to offer to this week's days, one at a time: a missed workout's comes first.
    /// None in the last week before a max day, which is for rest.
    func readChanges() async {
        let rests = maxDay.map { $0.daysOut(on: now) < 7 } ?? false
        let book = ProgramBook(context: context)
        missed = restoredSoFar == nil && !rests ? await book.missedDay(at: now) : nil
        legs = missed == nil && restoredSoFar == nil && !rests ? await book.legsAfterRun(at: now) : nil
    }

    /// Whether to move the day, after a week missed or something that hurts.
    var maxDayItem: WaitingItem? {
        // Which week the program goes on from comes first: it moves the days before a max day.
        guard timeOff.ask == nil else { return nil }
        return maxDayAsk.map { ask in
            WaitingItem.maxDay(ask, keep: { ProgramBook(context: context).keepMaxDay(ask.run) }) {
                ProgramBook(context: context).moveMaxDay(ask.run)
            }
        }
    }
}
