import DesignSystem
import Store
import SwiftUI

/// A max day on Today: its card on the day and the two before, and whether to move it.
extension HomeScreen {
    /// Today's card, or the max day's in its place.
    @ViewBuilder var mainCard: some View {
        if let maxDay, let day = maxDay.today(at: now) {
            MaxDayCard(run: maxDay, today: day, now: now, onRoute: onRoute).zoomSource(HomeRoute.startMaxDay.zoomID)
        } else if let ask = timeOff.ask {
            timeOffCard(ask)
        } else {
            todayCard
        }
    }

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
