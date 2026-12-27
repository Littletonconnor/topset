import Foundation

public struct UNAuthorizationOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4)
}

public struct UNNotificationPresentationOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), list = Self(rawValue: 8)
    public static let banner = Self(rawValue: 16)
}

public struct UNNotificationActionOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let authenticationRequired = Self(rawValue: 1), destructive = Self(rawValue: 2)
    public static let foreground = Self(rawValue: 4)
}

public struct UNNotificationCategoryOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let customDismissAction = Self(rawValue: 1)
}

public enum UNAuthorizationStatus: Int, Sendable { case notDetermined, denied, authorized, provisional, ephemeral }
public enum UNNotificationInterruptionLevel: UInt, Sendable { case passive, active, timeSensitive, critical }

public struct UNNotificationSoundName: Hashable, Sendable {
    public init(_ name: String) {}
    public init(rawValue: String) {}
}

public final class UNNotificationSound: @unchecked Sendable {
    public static let `default` = UNNotificationSound(named: UNNotificationSoundName(""))
    public init(named: UNNotificationSoundName) {}
}

public class UNNotificationContent: @unchecked Sendable {
    public internal(set) var title = "", subtitle = "", body = "", categoryIdentifier = "", threadIdentifier = ""
    public internal(set) var userInfo: [AnyHashable: Any] = [:]
    public internal(set) var sound: UNNotificationSound?
    public internal(set) var interruptionLevel = UNNotificationInterruptionLevel.active
    public internal(set) var relevanceScore = 0.0
    init() {}
}

public final class UNMutableNotificationContent: UNNotificationContent, @unchecked Sendable {
    override public init() { super.init() }
    override public var title: String {
        get { super.title }
        set { super.title = newValue }
    }
    override public var subtitle: String {
        get { super.subtitle }
        set { super.subtitle = newValue }
    }
    override public var body: String {
        get { super.body }
        set { super.body = newValue }
    }
    override public var categoryIdentifier: String {
        get { super.categoryIdentifier }
        set { super.categoryIdentifier = newValue }
    }
    override public var threadIdentifier: String {
        get { super.threadIdentifier }
        set { super.threadIdentifier = newValue }
    }
    override public var userInfo: [AnyHashable: Any] {
        get { super.userInfo }
        set { super.userInfo = newValue }
    }
    override public var sound: UNNotificationSound? {
        get { super.sound }
        set { super.sound = newValue }
    }
    override public var interruptionLevel: UNNotificationInterruptionLevel {
        get { super.interruptionLevel }
        set { super.interruptionLevel = newValue }
    }
    override public var relevanceScore: Double {
        get { super.relevanceScore }
        set { super.relevanceScore = newValue }
    }
}

public class UNNotificationTrigger: @unchecked Sendable {
    public let repeats: Bool
    init(repeats: Bool) { self.repeats = repeats }
}

public final class UNCalendarNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
    public let dateComponents: DateComponents
    public init(dateMatching: DateComponents, repeats: Bool) {
        dateComponents = dateMatching
        super.init(repeats: repeats)
    }
    public func nextTriggerDate() -> Date? { Calendar.current.date(from: dateComponents) }
}

public final class UNTimeIntervalNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
    public let timeInterval: TimeInterval
    public init(timeInterval: TimeInterval, repeats: Bool) {
        self.timeInterval = timeInterval
        super.init(repeats: repeats)
    }
}

public final class UNNotificationRequest: @unchecked Sendable {
    public let identifier: String
    public let content: UNNotificationContent
    public let trigger: UNNotificationTrigger?
    public init(identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) {
        self.identifier = identifier
        self.content = content
        self.trigger = trigger
    }
}

public final class UNNotification: @unchecked Sendable {
    public let request: UNNotificationRequest
    public let date = Date.now
    init(request: UNNotificationRequest) { self.request = request }
}

public class UNNotificationResponse: @unchecked Sendable {
    public let notification: UNNotification
    public let actionIdentifier: String
    init(notification: UNNotification, actionIdentifier: String) {
        self.notification = notification
        self.actionIdentifier = actionIdentifier
    }
}

public let UNNotificationDefaultActionIdentifier = "com.apple.UNNotificationDefaultActionIdentifier"
public let UNNotificationDismissActionIdentifier = "com.apple.UNNotificationDismissActionIdentifier"

public final class UNNotificationActionIcon: Sendable {
    public init(systemImageName: String) {}
}

public final class UNNotificationAction: Sendable {
    public let identifier: String
    public let title: String
    public let options: UNNotificationActionOptions
    public init(
        identifier: String, title: String, options: UNNotificationActionOptions = [],
        icon: UNNotificationActionIcon? = nil
    ) {
        self.identifier = identifier
        self.title = title
        self.options = options
    }
}

public final class UNNotificationCategory: Hashable, Sendable {
    public let identifier: String
    public let actions: [UNNotificationAction]
    public init(
        identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String],
        options: UNNotificationCategoryOptions = []
    ) {
        self.identifier = identifier
        self.actions = actions
    }
    public static func == (lhs: UNNotificationCategory, rhs: UNNotificationCategory) -> Bool { lhs === rhs }
    public func hash(into hasher: inout Hasher) { hasher.combine(identifier) }
}

public final class UNNotificationSettings: Sendable {
    public let authorizationStatus = UNAuthorizationStatus.notDetermined
}

public protocol UNUserNotificationCenterDelegate: AnyObject {}

public final class UNUserNotificationCenter: @unchecked Sendable {
    public weak var delegate: (any UNUserNotificationCenterDelegate)?
    private static let shared = UNUserNotificationCenter()
    public static func current() -> UNUserNotificationCenter { shared }
    public func requestAuthorization(options: UNAuthorizationOptions = []) async throws -> Bool { false }
    public func notificationSettings() async -> UNNotificationSettings { UNNotificationSettings() }
    public func setNotificationCategories(_ categories: Set<UNNotificationCategory>) {}
    public func add(_ request: UNNotificationRequest) async throws {}
    @available(*, renamed: "add(_:)")
    public func add(
        _ request: UNNotificationRequest, withCompletionHandler: @escaping @Sendable ((any Error)?) -> Void
    ) {}
    public func add(_ request: UNNotificationRequest) {}
    public func pendingNotificationRequests() async -> [UNNotificationRequest] { [] }
    public func removePendingNotificationRequests(withIdentifiers: [String]) {}
    public func removeAllPendingNotificationRequests() {}
    public func removeAllDeliveredNotifications() {}
    public func removeDeliveredNotifications(withIdentifiers: [String]) {}
}
