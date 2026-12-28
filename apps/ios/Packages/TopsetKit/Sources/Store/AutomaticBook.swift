import Contracts
import Foundation
import SwiftData
import os

/// The switches for the challenges that start themselves. A tap lands in the
/// phone's copy first and is queued in the outbox in the same save.
@MainActor
public struct AutomaticBook {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "challenges")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// Turns one on or off. Off is also the no to a friend who turned it on.
    public func set(_ kind: AutomaticChallengesRecord.Kind, on: Bool, at date: Date = .now) {
        guard let state = FriendsBook(context: context).state() else { return }
        state.apply(state.automatic.setting(kind, on: on, startsOn: Self.startsOn(kind, at: date)))
        Outbox.enqueue(.putAutomatic, recordID: kind.rawValue, in: context, at: date)
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save a switch: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "challenges.automatic")
        }
    }

    /// The first day that counts, as the server works it out: this month from its 1st, or the next Monday, today included.
    static func startsOn(_ kind: AutomaticChallengesRecord.Kind, at date: Date) -> String? {
        let calendar = Calendar.iso
        let today = calendar.startOfDay(for: date)
        guard AutomaticChallengesRecord.off[kind]?.every == .week else {
            return calendar.dateInterval(of: .month, for: today).map { LocalDate.string(for: $0.start) }
        }
        guard let week = calendar.dateInterval(of: .weekOfYear, for: today) else { return nil }
        return LocalDate.string(for: week.start == today ? today : week.end)
    }
}
