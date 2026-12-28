public enum UIUserInterfaceStyle: Int, Sendable { case unspecified, light, dark }
public enum UIAccessibilityContrast: Int, Sendable {
    case unspecified = -1
    case normal, high
}
public struct UIContentSizeCategory: Hashable, Sendable {
    public init(_ size: some Hashable & Sendable) {}
}
@MainActor public protocol UIMutableTraits {
    var userInterfaceStyle: UIUserInterfaceStyle { get set }
    var accessibilityContrast: UIAccessibilityContrast { get set }
}
struct MutableTraits: UIMutableTraits {
    var userInterfaceStyle = UIUserInterfaceStyle.light
    var accessibilityContrast = UIAccessibilityContrast.normal
}
public final class UITraitCollection: NSObject, Sendable {
    public let userInterfaceStyle: UIUserInterfaceStyle
    public let accessibilityContrast: UIAccessibilityContrast
    public init(userInterfaceStyle: UIUserInterfaceStyle) {
        self.userInterfaceStyle = userInterfaceStyle
        accessibilityContrast = .normal
    }
    public init(preferredContentSizeCategory: UIContentSizeCategory) {
        userInterfaceStyle = .light
        accessibilityContrast = .normal
    }
    @MainActor public init(mutations: (inout any UIMutableTraits) -> Void) {
        var traits: any UIMutableTraits = MutableTraits()
        mutations(&traits)
        userInterfaceStyle = traits.userInterfaceStyle
        accessibilityContrast = traits.accessibilityContrast
    }
}
open class UIColor: NSObject, @unchecked Sendable {
    public let components: (red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat)
    let provider: (@Sendable (UITraitCollection) -> UIColor)?
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
        components = (red, green, blue, alpha)
        provider = nil
    }
    /// UIKit calls this off the main thread, so a closure that isn't `@Sendable` traps there.
    public init(dynamicProvider: @escaping @Sendable (UITraitCollection) -> UIColor) {
        components = (0, 0, 0, 1)
        provider = dynamicProvider
    }
    public convenience init(cgColor: CGColor) { self.init(red: 0, green: 0, blue: 0, alpha: 1) }
    public func resolvedColor(with traits: UITraitCollection) -> UIColor {
        provider?(traits).resolvedColor(with: traits) ?? self
    }
    public func withAlphaComponent(_ alpha: CGFloat) -> UIColor {
        UIColor(red: components.red, green: components.green, blue: components.blue, alpha: alpha)
    }
    @discardableResult public func getRed(
        _ red: UnsafeMutablePointer<CGFloat>?, green: UnsafeMutablePointer<CGFloat>?,
        blue: UnsafeMutablePointer<CGFloat>?,
        alpha: UnsafeMutablePointer<CGFloat>?
    ) -> Bool {
        red?.pointee = components.red
        green?.pointee = components.green
        blue?.pointee = components.blue
        alpha?.pointee = components.alpha
        return true
    }
    public var cgColor: CGColor {
        CGColor(red: components.red, green: components.green, blue: components.blue, alpha: components.alpha)
    }
    static let any = UIColor(red: 0, green: 0, blue: 0, alpha: 1)
    public static var label: UIColor { any }
    public static var secondaryLabel: UIColor { any }
    public static var tertiaryLabel: UIColor { any }
    public static var separator: UIColor { any }
    public static var systemBackground: UIColor { any }
    public static var secondarySystemBackground: UIColor { any }
    public static var systemGroupedBackground: UIColor { any }
    public static var secondarySystemGroupedBackground: UIColor { any }
    public static var tertiarySystemGroupedBackground: UIColor { any }
    public static var black: UIColor { any }
    public static var white: UIColor { any }
    public static var clear: UIColor { any }
    public static var systemBlue: UIColor { any }
}
public final class UIFont: NSObject, Sendable {
    public struct TextStyle: Hashable, Sendable {
        let name: String
        public static let largeTitle = Self(name: "largeTitle"), title1 = Self(name: "title1"),
            title2 = Self(name: "title2")
        public static let title3 = Self(name: "title3"), headline = Self(name: "headline"), body = Self(name: "body")
        public static let subheadline = Self(name: "subheadline"), callout = Self(name: "callout")
        public static let footnote = Self(name: "footnote"), caption1 = Self(name: "caption1")
        public static let caption2 = Self(name: "caption2")
    }
    public var capHeight: CGFloat { 12 }
    public var lineHeight: CGFloat { 20 }
    public var pointSize: CGFloat { 17 }
    public static func preferredFont(forTextStyle style: TextStyle) -> UIFont { UIFont() }
    public static func preferredFont(forTextStyle style: TextStyle, compatibleWith traits: UITraitCollection?) -> UIFont
    {
        UIFont()
    }
}
public final class UIImage: NSObject, @unchecked Sendable {
    /// What a view drawn as a picture holds here, so code that sends one carries on as on an iPhone.
    private var drawn: Data?
    public convenience init(standInFor name: String) {
        self.init()
        drawn = Data(name.utf8)
    }
    public class SymbolConfiguration: NSObject {}
    public class Configuration: NSObject {}
    public var size: CGSize { .zero }
    public var scale: CGFloat { 1 }
    public let cgImage: CGImage?
    public override init() { cgImage = nil }
    public init?(data: Data) { return nil }
    public init(cgImage: CGImage) { self.cgImage = cgImage }
    public init?(named name: String) { return nil }
    public init?(named name: String, in bundle: Bundle?, compatibleWith traits: UITraitCollection?) {
        guard AssetCatalog.holds(name, in: bundle) else { return nil }
        cgImage = nil
    }
    public init?(named name: String, in bundle: Bundle?, with configuration: Configuration?) {
        guard AssetCatalog.holds(name, in: bundle) else { return nil }
        cgImage = nil
    }
    public init?(systemName: String) { return nil }
    public func pngData() -> Data? { drawn }
    public func jpegData(compressionQuality: CGFloat) -> Data? { drawn }
    public func draw(in rect: CGRect) {}
}
public final class UIGraphicsImageRendererFormat: NSObject {
    public var scale: CGFloat = 1
    public var opaque = false
}
public final class UIGraphicsImageRendererContext: NSObject {}
public final class UIGraphicsImageRenderer: NSObject {
    public init(size: CGSize) {}
    public init(size: CGSize, format: UIGraphicsImageRendererFormat) {}
    public func image(actions: (UIGraphicsImageRendererContext) -> Void) -> UIImage { UIImage() }
    public func jpegData(
        withCompressionQuality quality: CGFloat, actions: (UIGraphicsImageRendererContext) -> Void
    ) -> Data { Data() }
    public func pngData(actions: (UIGraphicsImageRendererContext) -> Void) -> Data { Data() }
}
