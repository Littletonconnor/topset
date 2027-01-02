import Contracts
import Foundation
import Store
import Training

/// What each row of You is set to, and the lines its pages open with.
extension SettingsScreen {
    /// "Off" when nothing is ever sent; nil while anything is.
    static func notificationsValue(_ preferences: Preferences?) -> String? {
        guard let preferences else { return nil }
        let isOn =
            preferences.notifyAIDrafts || preferences.notifyWeeklySummary || preferences.notifyChallengeResults
            || (preferences.notifyReminder && preferences.reminderMinutes != nil)
        return isOn ? nil : String(localized: "Off")
    }

    /// What stops the lifter's data from reaching their account; nil while it does, or is only waiting to be online.
    static func syncValue(_ status: SyncService.Status, trouble: OutboxEntry.Failure?) -> String? {
        switch status {
        case .needsSignIn: String(localized: "Sign in again")
        case .pending where trouble == .refused: String(localized: "Not all saved")
        case .pending, .upToDate, .waitingForAccount: nil
        }
    }

    /// What sync does for this lifter: nothing leaves the phone before they have an account.
    static func syncFooter(for status: SyncService.Status) -> String {
        switch status {
        case .waitingForAccount: String(localized: "Sign in to back up your training to your Topset account.")
        case .needsSignIn, .upToDate, .pending:
            String(localized: "Logging works offline. Changes sync when you’re back online.")
        }
    }

    /// "Synced just now", "Synced 5 minutes ago", "Sending 2 changes".
    static func text(
        for status: SyncService.Status, syncedAt: Date? = nil, trouble: OutboxEntry.Failure? = nil, now: Date = .now
    ) -> String {
        switch status {
        case .waitingForAccount: String(localized: "On this phone only")
        case .upToDate:
            if let syncedAt {
                now.timeIntervalSince(syncedAt) < 60
                    ? String(localized: "Synced just now")
                    : String(
                        localized: "Synced \(syncedAt.formatted(.relative(presentation: .named, unitsStyle: .wide)))")
            } else {
                String(localized: "Up to date")
            }
        case .pending(let count):
            switch trouble {
            case .refused: String(localized: "A change didn’t go through")
            case .offline:
                count == 1
                    ? String(localized: "1 change sends when you’re online")
                    : String(localized: "\(count) changes send when you’re online")
            case .busy, nil:
                count == 1 ? String(localized: "Sending 1 change") : String(localized: "Sending \(count) changes")
            }
        case .needsSignIn: String(localized: "Sign in again to sync")
        }
    }

    /// "Strength · 1–3 years · 4 days a week", or without the goal where a title already says it. Asks for
    /// both until the lifter has given them.
    static func profileSummary(goal: Goal?, experience: Experience?, days: Int) -> String {
        let parts =
            [goal?.title, experience?.title].compactMap(\.self)
            + (days > 0 ? ["\(days) day\(days == 1 ? "" : "s") a week"] : [])
        return parts.isEmpty ? String(localized: "Add your goal and experience") : parts.joined(separator: " · ")
    }

    /// A goal in the lifter's own unit, to show what the field is for.
    static func goalExample(_ unit: WeightUnit) -> String {
        switch unit {
        case .pounds: String(localized: "Bench 275 by summer")
        case .kilograms: String(localized: "Bench 125 by summer")
        }
    }

    /// "Building muscle, 4 days a week". Asks for the goal until the lifter has given it. The days stay together, so a
    /// line too long for the page breaks at the comma.
    static func goalLine(_ goal: Goal?, days: Int) -> String {
        let week = days > 0 ? "\(days)\u{A0}day\(days == 1 ? "" : "s")\u{A0}a\u{A0}week" : nil
        guard let goal else { return week ?? String(localized: "Add your goal and experience") }
        return [goal.doing, week].compactMap(\.self).joined(separator: ", ")
    }

    /// The latest weight, or the waist for a lifter who logs only that; nil before either.
    static func bodyValue(_ rows: [BodyMetric], unit: WeightUnit = .current) -> String? {
        [MetricKind.bodyweightLb, .waistIn].lazy.compactMap { kind in
            BodyQuery.days(kind, in: rows).first.map { BodyText.text(kind, $0.value, unit: unit) }
        }.first
    }

    /// "Claude", "Claude and ChatGPT", or "3" past two; nil with none.
    static func connectionsValue(_ connections: [AIConnection]) -> String? {
        switch connections.count {
        case 0: nil
        case 1, 2: connections.map(\.displayName).formatted(.list(type: .and))
        default: connections.count.formatted()
        }
    }

    /// How the lifter signs in.
    static func accountValue(_ athlete: Athlete) -> String {
        switch athlete.signIn {
        case .apple: "Apple"
        case .email: String(localized: "Email")
        case .device: String(localized: "On this iPhone")
        }
    }
}
