import Store
import SwiftUI

extension View {
    /// Opens the day set on `day`: straight to its one run, ride or class, or to
    /// all of them when there were more.
    /// - Parameter all: every piece of cardio, for the records each one still holds.
    func opensCardio(_ day: Binding<RunDay?>, among all: [RunSummary]) -> some View {
        navigationDestination(item: day) { day in
            if let run = day.only {
                RunScreen(run: run, among: all)
            } else {
                RunDayScreen(day: day, all: all)
            }
        }
    }
}
