import Foundation
import SwiftData

/// The evening reminder to get to bed, for a week and then no more.
@MainActor
public enum BedReminder {
    /// Sets it, asking iOS first if it never has. False when iOS says no.
    public static func turnOn(
        _ bedtime: Bedtime, in context: ModelContext, permissions: SystemPermissions, now: Date = .now
    ) async -> Bool {
        let profile = Profile(context: context)
        let allowed = await permissions.allowNotifications(for: profile.current()?.preferences)
        profile.save()
        Diagnostics.note("bed reminder answered", area: "coach", ["on": .bool(allowed)])
        if allowed { AppNotifications.remindOfBed(bedtime, now: now) }
        return allowed
    }
}
