import DesignSystem
import Store
import SwiftUI

/// A max day on Today: its card on the day and the two before, and whether to move it.
extension HomeScreen {
    /// Today's card, or the max day's in its place.
    @ViewBuilder var mainCard: some View {
        if let maxDay, let day = maxDay.today(at: now) {
            MaxDayCard(run: maxDay, today: day, now: now, onRoute: onRoute).zoomSource(HomeRoute.startMaxDay.zoomID)
        } else {
            todayCard
        }
    }

    func readMaxDay() {
        maxDay = MaxDayRun.current(at: now)
        maxDayAsk = maxDay == nil ? nil : ProgramBook(context: context).maxDayAsk(at: now)
    }

    /// The last week is for rest: nothing missed moves onto it.
    var restsForMaxDay: Bool { maxDay.map { $0.daysOut(on: now) < 7 } ?? false }

    /// Whether to move the day, after a week missed or something that hurts.
    var maxDayItem: WaitingItem? {
        maxDayAsk.map { ask in
            WaitingItem.maxDay(ask, keep: { ProgramBook(context: context).keepMaxDay(ask.run) }) {
                ProgramBook(context: context).moveMaxDay(ask.run)
            }
        }
    }
}
