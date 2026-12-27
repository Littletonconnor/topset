import Foundation
import HealthKit
import Store

/// Steps by day, for the charts on Cardio.
extension HealthService {
    /// The first days an iPhone could have counted steps.
    nonisolated static let firstSteps = DateComponents(year: 2014, month: 9, day: 1)

    /// Shows Health's sheet, then reads every day of steps it gives before returning.
    public func askForSteps() async {
        guard await askForAccess() else { return }
        await readSteps()
    }

    /// Reads steps from the last day kept, or all of them when there are none yet:
    /// that is also how they arrive for a lifter who allows them later in Health.
    func readSteps(now: Date = .now, calendar: Calendar = .current) async {
        guard isAvailable, hasAsked else { return }
        let file = StepDaysFile()
        let last = await file.load().keys.max()
        let start = Self.stepsStart(last: last, now: now, calendar: calendar)
        let found = await HealthReader(store: store, calendar: calendar).steps(from: start, now: now)
        if !found.isEmpty { await file.keep(found) }
    }

    /// Goes over the last days again, since a watch hands its steps over late.
    nonisolated static func stepsStart(last: String?, now: Date, calendar: Calendar) -> Date {
        guard let last = last.flatMap({ LocalDate.date(from: $0) }) else {
            return calendar.date(from: firstSteps) ?? now
        }
        let recent = calendar.date(byAdding: .day, value: -days, to: now) ?? now
        return calendar.startOfDay(for: min(last, recent))
    }
}
