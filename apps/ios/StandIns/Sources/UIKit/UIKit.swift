@_exported import CoreGraphics
@_exported import UniformTypeIdentifiers

@MainActor open class UIResponder: NSObject {
    public nonisolated static let keyboardWillShowNotification = Notification.Name("keyboardWillShow")
    public nonisolated static let keyboardWillHideNotification = Notification.Name("keyboardWillHide")
    public nonisolated override init() { super.init() }
}
@MainActor open class UIView: UIResponder {
    public struct AutoresizingMask: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let flexibleWidth = Self(rawValue: 2), flexibleHeight = Self(rawValue: 16)
    }
    public var frame = CGRect.zero
    public var bounds: CGRect { frame }
    public var isHidden = false
    public var autoresizingMask: AutoresizingMask = []
    public private(set) var subviews: [UIView] = []
    public var backgroundColor: UIColor?
    public nonisolated override init() { super.init() }
    public init(frame: CGRect) {
        super.init()
        self.frame = frame
    }
    open func addSubview(_ view: UIView) { subviews.append(view) }
    open func layoutIfNeeded() {}
    open func setNeedsLayout() {}
}
open class UIScrollView: UIView {
    public var contentSize = CGSize.zero
    public var contentOffset = CGPoint.zero
}
open class UIControl: UIView {
    public struct Event: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let valueChanged = Self(rawValue: 4096), touchUpInside = Self(rawValue: 64)
    }
    open func addTarget(_ target: Any?, action: Selector, for events: Event) {}
    open func addAction(_ action: UIAction, for events: Event) {}
}
@MainActor public final class UIAction {
    public var sender: Any? { nil }
    public init(handler: @escaping (UIAction) -> Void) {}
}
open class UIDatePicker: UIControl {
    public enum Mode: Sendable { case time, date, dateAndTime, countDownTimer, yearAndMonth }
    public var date = Date()
    public var minimumDate: Date?
    public var maximumDate: Date?
    public var datePickerMode = Mode.date
    public var preferredDatePickerStyle = UIDatePickerStyle.automatic
    open func setDate(_ date: Date, animated: Bool) { self.date = date }
}
public enum UIDatePickerStyle: Sendable { case automatic, wheels, compact, inline }
open class UIWindow: UIView {
    public var rootViewController: UIViewController?
    public var isKeyWindow: Bool { false }
    @available(*, deprecated, message: "Use init(windowScene:) instead.")
    public override init(frame: CGRect) { super.init(frame: frame) }
    @available(*, deprecated, message: "Use init(windowScene:) instead.")
    public nonisolated override init() { super.init() }
    /// What a test makes, which has no scene to put a window in.
    public nonisolated static func withoutScene() -> UIWindow { UIWindow() }
    open func makeKeyAndVisible() {}
}
@MainActor open class UIScene: UIResponder {}
open class UIWindowScene: UIScene { public var windows: [UIWindow] { [] } }
@MainActor open class UIViewController: UIResponder {
    public let view: UIView! = UIView()
    public var extensionContext: NSExtensionContext? { nil }
    public init(nibName: String?, bundle: Bundle?) { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open func viewDidLoad() {}
    open func viewWillAppear(_ animated: Bool) {}
    open func viewDidAppear(_ animated: Bool) {}
    open func addChild(_ controller: UIViewController) {}
    open func didMove(toParent parent: UIViewController?) {}
}
@MainActor open class UINavigationController: UIViewController {
    public init() { super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
}
open class UIGestureRecognizer: NSObject {
    public enum State: Int, Sendable { case possible, began, changed, ended, cancelled, failed }
    public var state: State { .possible }
    public var isEnabled = true
}

@MainActor public protocol UIApplicationDelegate: AnyObject {}
public struct UIBackgroundTaskIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let invalid = Self(rawValue: 0)
}
@MainActor public final class UIApplication: UIResponder {
    public enum State: Int, Sendable { case active, inactive, background }
    public static let shared = UIApplication()
    public nonisolated static let willEnterForegroundNotification = Notification.Name("willEnterForeground")
    public nonisolated static let willResignActiveNotification = Notification.Name("willResignActive")
    public nonisolated static let didBecomeActiveNotification = Notification.Name("didBecomeActive")
    public nonisolated static let didEnterBackgroundNotification = Notification.Name("didEnterBackground")
    public nonisolated static let openNotificationSettingsURLString = "app-settings:notifications"
    public nonisolated static let openSettingsURLString = "app-settings:"
    nonisolated override init() { super.init() }
    public var applicationState: State { .active }
    public var isIdleTimerDisabled = false
    public var connectedScenes: Set<UIScene> { [] }
    @discardableResult public func open(_ url: URL) async -> Bool { false }
    public func beginBackgroundTask(
        withName name: String?, expirationHandler: (@MainActor @Sendable () -> Void)? = nil
    ) -> UIBackgroundTaskIdentifier { .invalid }
    public func endBackgroundTask(_ identifier: UIBackgroundTaskIdentifier) {}
}
@MainActor public enum UIAccessibility {
    public static var isReduceMotionEnabled: Bool { false }
    public static var isVoiceOverRunning: Bool { false }
}
public final class UIPasteboard: NSObject, @unchecked Sendable {
    public static let general = UIPasteboard()
    public var string: String?
    public var url: URL?
    public func setData(_ data: Data, forPasteboardType pasteboardType: String) {}
    /// Only the parts Topset asks about.
    public struct DetectedValues {
        public var probableWebURL: String { "" }
    }
    public func detectedPatterns(
        for keyPaths: Set<PartialKeyPath<DetectedValues>>
    ) async throws -> Set<PartialKeyPath<DetectedValues>> {
        let holdsLink = url != nil || string.flatMap(URL.init(string:))?.scheme?.hasPrefix("http") == true
        return holdsLink ? keyPaths.intersection([\.probableWebURL]) : []
    }
}
