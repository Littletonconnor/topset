/// The iOS permission prompts that onboarding's primers and Settings lead to.
/// `AppFeature` passes the real requests in, so no feature imports HealthKit,
/// and screens stay testable with `.none`.
public struct SystemPermissions: Sendable {
    /// Shows iOS's Health access sheet. Returns when the lifter answers.
    public var requestHealth: @MainActor @Sendable () async -> Void
    /// Whether iOS would still show its Health sheet. Once false, access
    /// changes only in the Health app.
    public var healthNeedsAsking: @MainActor @Sendable () async -> Bool
    /// Returns once what Health is handing over now has been saved; at once when nothing is being read.
    public var healthRead: @MainActor @Sendable () async -> Void
    /// Shows iOS's notification prompt the first time. Returns whether
    /// notifications are allowed.
    public var requestNotifications: @MainActor @Sendable () async -> Bool
    /// Whether iOS allows Topset's notifications now, without asking.
    public var notificationsAllowed: @MainActor @Sendable () async -> Bool
    /// Hands the body entries the lifter just typed or deleted to Apple Health.
    public var saveBodyToHealth: @MainActor @Sendable () async -> Void

    public init(
        requestHealth: @escaping @MainActor @Sendable () async -> Void,
        requestNotifications: @escaping @MainActor @Sendable () async -> Bool,
        notificationsAllowed: @escaping @MainActor @Sendable () async -> Bool,
        saveBodyToHealth: @escaping @MainActor @Sendable () async -> Void = {},
        healthNeedsAsking: @escaping @MainActor @Sendable () async -> Bool = { false },
        healthRead: @escaping @MainActor @Sendable () async -> Void = {}
    ) {
        self.requestHealth = requestHealth
        self.healthNeedsAsking = healthNeedsAsking
        self.healthRead = healthRead
        self.requestNotifications = requestNotifications
        self.notificationsAllowed = notificationsAllowed
        self.saveBodyToHealth = saveBodyToHealth
    }

    /// Whether notifications are allowed, asking iOS if it never has.
    @MainActor
    public func allowNotifications(for preferences: Preferences?) async -> Bool {
        if await notificationsAllowed() { return true }
        guard let preferences, !preferences.askedForNotifications else { return false }
        preferences.askedForNotifications = true
        return await requestNotifications()
    }

    /// Asks nothing and allows nothing, for previews and tests.
    public static let none = SystemPermissions(
        requestHealth: {}, requestNotifications: { false }, notificationsAllowed: { false })
}
