/// The iOS permission prompts that onboarding's primers and Settings lead to.
/// `AppFeature` passes the real requests in, so no feature imports HealthKit,
/// and screens stay testable with `.none`.
public struct SystemPermissions: Sendable {
    /// Shows iOS's Health access sheet. Returns when the lifter answers.
    public var requestHealth: @MainActor @Sendable () async -> Void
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
        saveBodyToHealth: @escaping @MainActor @Sendable () async -> Void = {}
    ) {
        self.requestHealth = requestHealth
        self.requestNotifications = requestNotifications
        self.notificationsAllowed = notificationsAllowed
        self.saveBodyToHealth = saveBodyToHealth
    }

    /// Asks nothing and allows nothing, for previews and tests.
    public static let none = SystemPermissions(
        requestHealth: {}, requestNotifications: { false }, notificationsAllowed: { false })
}
