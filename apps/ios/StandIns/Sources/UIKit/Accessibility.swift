import Foundation

/// What VoiceOver reads of an object on screen. Nothing is on screen here.
extension NSObject {
    @MainActor public var isAccessibilityElement: Bool { false }
    @MainActor public var accessibilityLabel: String? { nil }
    @MainActor public var accessibilityValue: String? { nil }
    @MainActor public var accessibilityIdentifier: String? { nil }
    @MainActor public var accessibilityFrame: CGRect { .zero }
    @MainActor public var accessibilityElements: [Any]? { nil }
    @MainActor public func accessibilityElementCount() -> Int { 0 }
    @MainActor public func accessibilityElement(at index: Int) -> Any? { nil }
}
