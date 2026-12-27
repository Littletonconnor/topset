import Foundation
import HealthKit
import Store

/// Steps by day, for the charts on Cardio.
extension HealthService {
    /// Shows Health's sheet, then reads every day of steps it gives before returning.
    public func askForSteps() async {
        guard await askForAccess() else { return }
        await readSteps()
    }

    /// Reads steps from the last day kept, or all of them when there are none yet:
    /// that is also how they arrive for a lifter who allows them later in Health.
    /// With none kept and none to read, it costs one small query.
    func readSteps(now: Date = .now, calendar: Calendar = .current) async {
        guard isAvailable, hasAsked else { return }
        let file = StepDaysFile()
        let reader = HealthReader(store: store, calendar: calendar)
        let last = await file.load().keys.max()
        let first = last == nil ? await reader.firstStep() : nil
        guard let start = Self.stepsStart(last: last, first: first, now: now, calendar: calendar) else { return }
        let found = await reader.steps(from: start, now: now)
        if !found.isEmpty { await file.keep(found) }
    }

    /// The first step in Health when no day is kept, and nil when there is none.
    /// Later reads go over the last days again, since a watch hands its steps over late.
    nonisolated static func stepsStart(last: String?, first: Date?, now: Date, calendar: Calendar) -> Date? {
        guard let last = last.flatMap({ LocalDate.date(from: $0) }) else {
            return first.map { calendar.startOfDay(for: $0) }
        }
        let recent = calendar.date(byAdding: .day, value: -days, to: now) ?? now
        return calendar.startOfDay(for: min(last, recent))
    }
}
