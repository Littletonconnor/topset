@_exported import Accessibility

public struct AccessibilityTraits: SetAlgebra, Sendable {
    public typealias Element = AccessibilityTraits
    var bits: UInt64 = 0
    public init() {}
    init(bits: UInt64) { self.bits = bits }
    public static let isButton = Self(bits: 1), isHeader = Self(bits: 2), isSelected = Self(bits: 4),
        isLink = Self(bits: 8)
    public static let isImage = Self(bits: 16), isStaticText = Self(bits: 32), updatesFrequently = Self(bits: 64)
    public static let isToggle = Self(bits: 128), isModal = Self(bits: 256), isSearchField = Self(bits: 512)
    public static let allowsDirectInteraction = Self(bits: 1024), isSummaryElement = Self(bits: 2048),
        startsMediaSession = Self(bits: 4096)
    public func contains(_ member: Self) -> Bool { bits & member.bits == member.bits }
    public func union(_ other: Self) -> Self { Self(bits: bits | other.bits) }
    public func intersection(_ other: Self) -> Self { Self(bits: bits & other.bits) }
    public func symmetricDifference(_ other: Self) -> Self { Self(bits: bits ^ other.bits) }
    @discardableResult public mutating func insert(_ new: Self) -> (inserted: Bool, memberAfterInsert: Self) {
        formUnion(new)
        return (true, new)
    }
    @discardableResult public mutating func remove(_ member: Self) -> Self? {
        bits &= ~member.bits
        return member
    }
    @discardableResult public mutating func update(with new: Self) -> Self? {
        formUnion(new)
        return new
    }
    public mutating func formUnion(_ other: Self) { bits |= other.bits }
    public mutating func formIntersection(_ other: Self) { bits &= other.bits }
    public mutating func formSymmetricDifference(_ other: Self) { bits ^= other.bits }
}
public struct AccessibilityChildBehavior: Hashable, Sendable {
    public static let ignore = Self(), contain = Self(), combine = Self()
}
public struct AccessibilityActionKind: Equatable, Sendable {
    public static let `default` = Self(), escape = Self(), magicTap = Self(), delete = Self(), showMenu = Self()
    public init(named name: Text) {}
    init() {}
}
public enum AccessibilityAdjustmentDirection: Sendable { case increment, decrement }
public enum AccessibilityHeadingLevel: UInt, Sendable { case unspecified, h1, h2, h3, h4, h5, h6 }
public struct AccessibilityLabeledPairRole: Sendable {}
extension View {
    nonisolated public func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityChildren<V: View>(@ViewBuilder children: () -> V) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityRepresentation<V: View>(@ViewBuilder representation: () -> V) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityHidden(_ hidden: Bool) -> some View { Modified(self) }
    nonisolated public func accessibilityLabel(_ label: Text) -> some View { Modified(self, .labels([label])) }
    nonisolated public func accessibilityLabel(_ label: LocalizedStringKey) -> some View {
        Modified(self, .labels([Text(label)]))
    }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: LocalizedStringResource) -> some View {
        Modified(self, .labels([Text(label)]))
    }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: some StringProtocol) -> some View {
        Modified(self, .labels([Text(label)]))
    }
    nonisolated public func accessibilityLabel<V: View>(@ViewBuilder content: (PlaceholderContentView<Self>) -> V)
        -> some View
    { Modified(self) }
    nonisolated public func accessibilityValue(_ value: Text) -> some View { Modified(self, with: [value]) }
    nonisolated public func accessibilityValue(_ value: LocalizedStringKey) -> some View {
        Modified(self, with: [Text(value)])
    }
    @_disfavoredOverload nonisolated public func accessibilityValue(_ value: some StringProtocol) -> some View {
        Modified(self, with: [Text(value)])
    }
    nonisolated public func accessibilityHint(_ hint: Text) -> some View { Modified(self) }
    nonisolated public func accessibilityHint(_ hint: LocalizedStringKey) -> some View { Modified(self) }
    @_disfavoredOverload nonisolated public func accessibilityHint(_ hint: some StringProtocol) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityInputLabels(_ labels: [Text]) -> some View { Modified(self) }
    nonisolated public func accessibilityInputLabels(_ labels: [LocalizedStringKey]) -> some View { Modified(self) }
    @_disfavoredOverload nonisolated public func accessibilityInputLabels<S: StringProtocol>(_ labels: [S]) -> some View
    { Modified(self) }
    nonisolated public func accessibilityIdentifier(_ identifier: String) -> some View { Modified(self) }
    nonisolated public func accessibilityAddTraits(_ traits: AccessibilityTraits) -> some View { Modified(self) }
    nonisolated public func accessibilityRemoveTraits(_ traits: AccessibilityTraits) -> some View { Modified(self) }
    nonisolated public func accessibilitySortPriority(_ priority: Double) -> some View { Modified(self) }
    nonisolated public func accessibilityHeading(_ level: AccessibilityHeadingLevel) -> some View { Modified(self) }
    nonisolated public func accessibilityAction(
        _ kind: AccessibilityActionKind = .default, _ handler: @escaping () -> Void
    ) -> some View { Modified(self) }
    nonisolated public func accessibilityAction(named name: Text, _ handler: @escaping () -> Void) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityAction(named name: LocalizedStringKey, _ handler: @escaping () -> Void)
        -> some View
    { Modified(self) }
    @_disfavoredOverload nonisolated public func accessibilityAction(
        named name: some StringProtocol, _ handler: @escaping () -> Void
    ) -> some View { Modified(self) }
    nonisolated public func accessibilityActions<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityAdjustableAction(
        _ handler: @escaping (AccessibilityAdjustmentDirection) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func accessibilityFocused<V: Hashable>(
        _ binding: AccessibilityFocusState<V>.Binding, equals value: V
    ) -> some View { Modified(self) }
    nonisolated public func accessibilityFocused(_ condition: AccessibilityFocusState<Bool>.Binding) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityRespondsToUserInteraction(_ responds: Bool = true) -> some View {
        Modified(self)
    }
    nonisolated public func accessibilityShowsLargeContentViewer() -> some View { Modified(self) }
    nonisolated public func accessibilityShowsLargeContentViewer<V: View>(@ViewBuilder _ content: () -> V) -> some View
    { Modified(self) }
    nonisolated public func accessibilityIgnoresInvertColors(_ active: Bool = true) -> some View { Modified(self) }
    nonisolated public func accessibilityLinkedGroup(id: some Hashable, in namespace: Namespace.ID) -> some View {
        Modified(self)
    }
}
extension View {
    nonisolated public func accessibilityChartDescriptor(_ representable: some AXChartDescriptorRepresentable)
        -> some View
    { Modified(self) }
}
