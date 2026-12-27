import Contracts
import Foundation
import Store
import Training

/// The one-line values under each row of You.
extension SettingsScreen {
    /// "Reminders, weekly summary", in the order the page lists them, or "Off".
    static func notificationsSummary(drafts: Bool, reminders: Bool, weekly: Bool, challenges: Bool) -> String {
        let on = [
            reminders ? String(localized: "reminders") : nil,
            weekly ? String(localized: "weekly summary") : nil,
            challenges ? String(localized: "challenge results") : nil,
            drafts ? String(localized: "drafts") : nil,
        ].compactMap { $0 }
        guard let first = on.first else { return String(localized: "Off") }
        return ([first.prefix(1).uppercased() + first.dropFirst()] + on.dropFirst()).joined(separator: ", ")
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

    /// The Body row's detail: the latest weight and waist, or what to log first.
    static func bodySummary(_ rows: [BodyMetric], unit: WeightUnit = .current) -> String {
        let parts = [MetricKind.bodyweightLb, .waistIn].compactMap { kind -> String? in
            guard let day = BodyQuery.days(kind, in: rows).first else { return nil }
            let text = BodyText.text(kind, day.value, unit: unit)
            return kind == .bodyweightLb ? text : "\(BodyText.title(kind).lowercased()) \(text)"
        }
        return parts.isEmpty ? "Weight, measurements, photos" : parts.joined(separator: " · ")
    }

    /// "Pounds · Downtown Gym".
    static func unitsSummary(_ athlete: Athlete) -> String {
        let gym = athlete.defaultGym?.name.trimmingCharacters(in: .whitespaces) ?? ""
        let unit =
            athlete.preferences?.units == .kilograms ? String(localized: "Kilograms") : String(localized: "Pounds")
        return ([unit] + (gym.isEmpty ? [] : [gym])).joined(separator: " · ")
    }

    /// "Add reps, then weight · RPE on working sets", or "reps left on working sets" in a lifter's first year.
    static func trainingSummary(_ preferences: Preferences?, effort: EffortScale = .current) -> String {
        let progression = (preferences?.progression ?? .double).title
        let asked = effort == .rpe ? "RPE" : "reps left"
        let rpe: String =
            switch preferences?.rpePrompt ?? .working {
            case .never: effort == .rpe ? "no RPE" : "effort not asked"
            case .working: "\(asked) on working sets"
            case .every: "\(asked) on every set"
            }
        return "\(progression) · \(rpe)"
    }

    /// "Full haptics · Sounds on", "Minimal haptics · Sounds off", "Haptics off · Sounds on".
    static func soundsSummary(_ preferences: Preferences?) -> String {
        let haptics: String =
            switch preferences?.haptics ?? .full {
            case .full: "Full haptics"
            case .minimal: "Minimal haptics"
            case .off: "Haptics off"
            }
        return "\(haptics) · \(preferences?.sounds ?? true ? "Sounds on" : "Sounds off")"
    }

    /// "Claude connected", "Claude and ChatGPT connected", or the ones that can be.
    static func connectionsSummary(_ connections: [AIConnection]) -> String {
        connections.isEmpty
            ? String(localized: "Claude, ChatGPT and others")
            : String(localized: "\(connections.map(\.displayName).formatted(.list(type: .and))) connected")
    }

    static func accountSummary(_ athlete: Athlete) -> String {
        switch athlete.signIn {
        case .apple: String(localized: "Signed in with Apple")
        case .email: athlete.email ?? String(localized: "Signed in with email")
        case .device: String(localized: "Only on this iPhone")
        }
    }

    static func notificationsSummary(_ preferences: Preferences?) -> String {
        guard let preferences else { return "" }
        return notificationsSummary(
            drafts: preferences.notifyAIDrafts,
            reminders: preferences.notifyReminder && preferences.reminderMinutes != nil,
            weekly: preferences.notifyWeeklySummary,
            challenges: preferences.notifyChallengeResults)
    }
}
