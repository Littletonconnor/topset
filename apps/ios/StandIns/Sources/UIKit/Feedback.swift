@MainActor open class UIFeedbackGenerator: NSObject { public func prepare() {} }
public final class UINotificationFeedbackGenerator: UIFeedbackGenerator {
    public enum FeedbackType: Int, Sendable { case success, warning, error }
    public func notificationOccurred(_ type: FeedbackType) {}
}
public final class UISelectionFeedbackGenerator: UIFeedbackGenerator { public func selectionChanged() {} }
public final class UIImpactFeedbackGenerator: UIFeedbackGenerator {
    public enum FeedbackStyle: Int, Sendable { case light, medium, heavy, soft, rigid }
    public init(style: FeedbackStyle) {}
    public func impactOccurred() {}
    public func impactOccurred(intensity: CGFloat) {}
}
@MainActor public class UIActivity: NSObject {
    public nonisolated struct ActivityType: Hashable, Sendable { let name: String }
}
public final class UIActivityViewController: UIViewController {
    public init(activityItems: [Any], applicationActivities: [UIActivity]?) { super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { fatalError("Nothing is loaded from a file here") }
}
@MainActor public protocol UIActivityItemSource: NSObjectProtocol {
    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any
    func activityViewController(
        _ controller: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?
    ) -> Any?
}
public enum UIKeyboardType: Int, Sendable {
    case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad, namePhonePad, emailAddress,
        decimalPad
}
public struct UITextContentType: Hashable, Sendable {
    public static let name = Self(), emailAddress = Self(), oneTimeCode = Self(), username = Self(), password = Self()
    public static let givenName = Self(), nickname = Self(), URL = Self()
}
