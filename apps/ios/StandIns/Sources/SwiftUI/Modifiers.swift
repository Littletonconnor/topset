extension View {
    // Size and place.
    nonisolated public func padding(_ insets: EdgeInsets) -> some View { Modified(self) }
    nonisolated public func padding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View { Modified(self) }
    nonisolated public func padding(_ length: CGFloat) -> some View { Modified(self) }
    nonisolated public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center)
        -> some View
    { Modified(self) }
    nonisolated public func frame(
        minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil,
        idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center
    ) -> some View { Modified(self) }
    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center) -> some View {
        Modified(self)
    }
    nonisolated public func containerRelativeFrame(
        _ axes: Axis.Set, alignment: Alignment = .center, _ length: @escaping (CGFloat, Axis) -> CGFloat
    ) -> some View { Modified(self) }
    nonisolated public func containerRelativeFrame(
        _ axes: Axis.Set, count: Int, span: Int = 1, spacing: CGFloat, alignment: Alignment = .center
    ) -> some View { Modified(self) }
    nonisolated public func fixedSize() -> some View { Modified(self) }
    nonisolated public func fixedSize(horizontal: Bool, vertical: Bool) -> some View { Modified(self) }
    nonisolated public func layoutPriority(_ value: Double) -> some View { Modified(self) }
    nonisolated public func layoutValue<K: LayoutValueKey>(key: K.Type, value: K.Value) -> some View { Modified(self) }
    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { Modified(self) }
    nonisolated public func offset(_ offset: CGSize) -> some View { Modified(self) }
    nonisolated public func position(x: CGFloat = 0, y: CGFloat = 0) -> some View { Modified(self) }
    nonisolated public func position(_ position: CGPoint) -> some View { Modified(self) }
    nonisolated public func aspectRatio(_ ratio: CGFloat? = nil, contentMode: ContentMode) -> some View {
        Modified(self)
    }
    nonisolated public func aspectRatio(_ size: CGSize, contentMode: ContentMode) -> some View { Modified(self) }
    nonisolated public func scaledToFit() -> some View { Modified(self) }
    nonisolated public func scaledToFill() -> some View { Modified(self) }
    nonisolated public func alignmentGuide(
        _ guide: HorizontalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat
    ) -> some View { Modified(self) }
    nonisolated public func alignmentGuide(
        _ guide: VerticalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat
    ) -> some View { Modified(self) }
    nonisolated public func gridCellColumns(_ count: Int) -> some View { Modified(self) }
    nonisolated public func gridCellUnsizedAxes(_ axes: Axis.Set) -> some View { Modified(self) }
    nonisolated public func gridCellAnchor(_ anchor: UnitPoint) -> some View { Modified(self) }
    nonisolated public func gridColumnAlignment(_ guide: HorizontalAlignment) -> some View { Modified(self) }
    nonisolated public func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View {
        Modified(self)
    }
    nonisolated public func safeAreaPadding(_ insets: EdgeInsets) -> some View { Modified(self) }
    nonisolated public func safeAreaPadding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View {
        Modified(self)
    }
    nonisolated public func safeAreaInset<V: View>(
        edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
        @ViewBuilder content: () -> V
    ) -> some View { Modified(self, with: [content()]) }
    nonisolated public func safeAreaBar<V: View>(
        edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
        @ViewBuilder content: () -> V
    ) -> some View { Modified(self, with: [content()]) }
    nonisolated public func zIndex(_ value: Double) -> some View { Modified(self) }
    nonisolated public func coordinateSpace(_ name: NamedCoordinateSpace) -> some View { Modified(self) }
    nonisolated public func onGeometryChange<T: Equatable & Sendable>(
        for type: T.Type, of transform: @escaping @Sendable (GeometryProxy) -> T, action: @escaping (T) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func onGeometryChange<T: Equatable & Sendable>(
        for type: T.Type, of transform: @escaping @Sendable (GeometryProxy) -> T, action: @escaping (T, T) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func visualEffect(
        _ effect: @escaping @Sendable (EmptyVisualEffect, GeometryProxy) -> some VisualEffect
    ) -> some View { Modified(self) }

    // Drawing.
    nonisolated public func foregroundStyle<S: ShapeStyle>(_ style: S) -> some View { Modified(self) }
    nonisolated public func foregroundStyle<S1: ShapeStyle, S2: ShapeStyle>(_ primary: S1, _ secondary: S2) -> some View
    { Modified(self) }
    nonisolated public func foregroundStyle<S1: ShapeStyle, S2: ShapeStyle, S3: ShapeStyle>(
        _ primary: S1, _ secondary: S2, _ tertiary: S3
    ) -> some View { Modified(self) }
    nonisolated public func tint(_ tint: Color?) -> some View { Modified(self) }
    nonisolated public func tint<S: ShapeStyle>(_ tint: S?) -> some View { Modified(self) }
    nonisolated public func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V)
        -> some View
    { Modified(self, with: [content()]) }
    nonisolated public func background(ignoresSafeAreaEdges edges: Edge.Set = .all) -> some View { Modified(self) }
    nonisolated public func background<S: ShapeStyle>(_ style: S, ignoresSafeAreaEdges edges: Edge.Set = .all)
        -> some View
    { Modified(self) }
    nonisolated public func background<S: ShapeStyle, T: Shape>(
        _ style: S, in shape: T, fillStyle: FillStyle = FillStyle()
    ) -> some View { Modified(self) }
    nonisolated public func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View
    { Modified(self, with: [content()]) }
    nonisolated public func overlay<S: ShapeStyle>(_ style: S, ignoresSafeAreaEdges edges: Edge.Set = .all) -> some View
    { Modified(self) }
    nonisolated public func overlay<S: ShapeStyle, T: Shape>(
        _ style: S, in shape: T, fillStyle: FillStyle = FillStyle()
    ) -> some View { Modified(self) }
    @_disfavoredOverload nonisolated public func overlay<V: View>(_ overlay: V, alignment: Alignment = .center)
        -> some View
    { Modified(self, with: [overlay]) }
    @_disfavoredOverload nonisolated public func background<V: View>(_ background: V, alignment: Alignment = .center)
        -> some View
    { Modified(self, with: [background]) }
    nonisolated public func clipShape<S: Shape>(_ shape: S, style: FillStyle = FillStyle()) -> some View {
        Modified(self)
    }
    nonisolated public func clipped(antialiased: Bool = false) -> some View { Modified(self) }
    nonisolated public func contentShape<S: Shape>(_ shape: S, eoFill: Bool = false) -> some View { Modified(self) }
    nonisolated public func contentShape<S: Shape>(_ kind: ContentShapeKinds, _ shape: S, eoFill: Bool = false)
        -> some View
    { Modified(self) }
    nonisolated public func containerShape<T: InsettableShape>(_ shape: T) -> some View { Modified(self) }
    nonisolated public func mask<Mask: View>(alignment: Alignment = .center, @ViewBuilder _ mask: () -> Mask)
        -> some View
    { Modified(self) }
    @_disfavoredOverload nonisolated public func mask<Mask: View>(_ mask: Mask) -> some View { Modified(self) }
    nonisolated public func opacity(_ opacity: Double) -> some View { Modified(self) }
    nonisolated public func hidden() -> some View { Modified(self) }
    nonisolated public func blur(radius: CGFloat, opaque: Bool = false) -> some View { Modified(self) }
    nonisolated public func brightness(_ amount: Double) -> some View { Modified(self) }
    nonisolated public func saturation(_ amount: Double) -> some View { Modified(self) }
    nonisolated public func grayscale(_ amount: Double) -> some View { Modified(self) }
    nonisolated public func colorMultiply(_ color: Color) -> some View { Modified(self) }
    nonisolated public func blendMode(_ mode: BlendMode) -> some View { Modified(self) }
    nonisolated public func compositingGroup() -> some View { Modified(self) }
    nonisolated public func drawingGroup(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear) -> some View
    { Modified(self) }
    nonisolated public func shadow(color: Color = Color.black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0)
        -> some View
    { Modified(self) }
    nonisolated public func rotationEffect(_ angle: Angle, anchor: UnitPoint = .center) -> some View { Modified(self) }
    nonisolated public func rotation3DEffect(
        _ angle: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center
    ) -> some View { Modified(self) }
    nonisolated public func scaleEffect(_ scale: CGFloat, anchor: UnitPoint = .center) -> some View { Modified(self) }
    nonisolated public func scaleEffect(_ scale: CGSize, anchor: UnitPoint = .center) -> some View { Modified(self) }
    nonisolated public func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some View {
        Modified(self)
    }
    nonisolated public func transformEffect(_ transform: CGAffineTransform) -> some View { Modified(self) }
    nonisolated public func glassEffect(_ glass: Glass = .regular, in shape: some Shape = .capsule) -> some View {
        Modified(self)
    }
    nonisolated public func glassEffectID(_ id: (some Hashable & Sendable)?, in namespace: Namespace.ID) -> some View {
        Modified(self)
    }
    nonisolated public func preferredColorScheme(_ scheme: ColorScheme?) -> some View { Modified(self) }
    nonisolated public func backgroundStyle(_ style: some ShapeStyle) -> some View { Modified(self) }

    // Type.
    nonisolated public func font(_ font: Font?) -> some View { Modified(self) }
    nonisolated public func fontWeight(_ weight: Font.Weight?) -> some View { Modified(self) }
    nonisolated public func fontWidth(_ width: Font.Width?) -> some View { Modified(self) }
    nonisolated public func fontDesign(_ design: Font.Design?) -> some View { Modified(self) }
    nonisolated public func bold(_ isActive: Bool = true) -> some View { Modified(self) }
    nonisolated public func italic(_ isActive: Bool = true) -> some View { Modified(self) }
    nonisolated public func monospacedDigit() -> some View { Modified(self) }
    nonisolated public func kerning(_ kerning: CGFloat) -> some View { Modified(self) }
    nonisolated public func tracking(_ tracking: CGFloat) -> some View { Modified(self) }
    nonisolated public func underline(
        _ isActive: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil
    ) -> some View { Modified(self) }
    nonisolated public func strikethrough(
        _ isActive: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil
    ) -> some View { Modified(self) }
    nonisolated public func textCase(_ textCase: Text.Case?) -> some View { Modified(self) }
    nonisolated public func lineLimit(_ number: Int?) -> some View { Modified(self) }
    nonisolated public func lineLimit(_ limit: ClosedRange<Int>) -> some View { Modified(self) }
    nonisolated public func lineLimit(_ limit: PartialRangeFrom<Int>) -> some View { Modified(self) }
    nonisolated public func lineLimit(_ limit: PartialRangeThrough<Int>) -> some View { Modified(self) }
    nonisolated public func lineLimit(_ limit: Int, reservesSpace: Bool) -> some View { Modified(self) }
    nonisolated public func lineSpacing(_ spacing: CGFloat) -> some View { Modified(self) }
    nonisolated public func multilineTextAlignment(_ alignment: TextAlignment) -> some View { Modified(self) }
    nonisolated public func minimumScaleFactor(_ factor: CGFloat) -> some View { Modified(self) }
    nonisolated public func allowsTightening(_ flag: Bool) -> some View { Modified(self) }
    nonisolated public func truncationMode(_ mode: Text.TruncationMode) -> some View { Modified(self) }
    nonisolated public func dynamicTypeSize(_ size: DynamicTypeSize) -> some View {
        Modified(self, .sets { $0.dynamicTypeSize = size })
    }
    nonisolated public func dynamicTypeSize<T: RangeExpression>(_ range: T) -> some View
    where T.Bound == DynamicTypeSize { Modified(self) }
    nonisolated public func imageScale(_ scale: Image.Scale) -> some View { Modified(self) }
    nonisolated public func symbolRenderingMode(_ mode: SymbolRenderingMode?) -> some View { Modified(self) }
    nonisolated public func symbolVariant(_ variant: SymbolVariants) -> some View { Modified(self) }
    nonisolated public func textSelection(_ selectability: some TextSelectability) -> some View { Modified(self) }
    nonisolated public func redacted(reason: RedactionReasons) -> some View { Modified(self) }
    nonisolated public func unredacted() -> some View { Modified(self) }
    nonisolated public func privacySensitive(_ sensitive: Bool = true) -> some View { Modified(self) }

    // Controls.
    nonisolated public func buttonStyle<S: ButtonStyle>(_ style: S) -> some View { Modified(self) }
    nonisolated public func buttonStyle<S: PrimitiveButtonStyle>(_ style: S) -> some View { Modified(self) }
    nonisolated public func buttonBorderShape(_ shape: ButtonBorderShape) -> some View { Modified(self) }
    nonisolated public func buttonRepeatBehavior(_ behavior: ButtonRepeatBehavior) -> some View { Modified(self) }
    nonisolated public func buttonSizing(_ sizing: ButtonSizing) -> some View { Modified(self) }
    nonisolated public func controlSize(_ size: ControlSize) -> some View { Modified(self) }
    nonisolated public func labelStyle<S: LabelStyle>(_ style: S) -> some View { Modified(self) }
    nonisolated public func labelsHidden() -> some View { Modified(self) }
    nonisolated public func labelsVisibility(_ visibility: Visibility) -> some View { Modified(self) }
    nonisolated public func pickerStyle(_ style: some PickerStyle) -> some View { Modified(self) }
    nonisolated public func toggleStyle(_ style: some ToggleStyle) -> some View { Modified(self) }
    nonisolated public func datePickerStyle(_ style: some DatePickerStyle) -> some View { Modified(self) }
    nonisolated public func textFieldStyle(_ style: some TextFieldStyle) -> some View { Modified(self) }
    nonisolated public func progressViewStyle(_ style: some ProgressViewStyle) -> some View { Modified(self) }
    nonisolated public func tabViewStyle(_ style: some TabViewStyle) -> some View { Modified(self) }
    nonisolated public func menuOrder(_ order: MenuOrder) -> some View { Modified(self) }
    nonisolated public func menuIndicator(_ visibility: Visibility) -> some View { Modified(self) }
    nonisolated public func menuActionDismissBehavior(_ behavior: MenuActionDismissBehavior) -> some View {
        Modified(self)
    }
    nonisolated public func tag<V: Hashable>(_ tag: V, includeOptional: Bool = true) -> some View { Modified(self) }
    nonisolated public func id<ID: Hashable>(_ id: ID) -> some View { Modified(self) }
    nonisolated public func badge(_ count: Int) -> some View { Modified(self) }
    nonisolated public func badge(_ label: Text?) -> some View { Modified(self) }
    nonisolated public func badge(_ key: LocalizedStringKey) -> some View { Modified(self, with: [Text(key)]) }
    @_disfavoredOverload nonisolated public func badge(_ label: some StringProtocol) -> some View { Modified(self) }
    nonisolated public func disabled(_ disabled: Bool) -> some View {
        Modified(self, .sets { $0.isEnabled = $0.isEnabled && !disabled })
    }
    nonisolated public func allowsHitTesting(_ enabled: Bool) -> some View { Modified(self) }
    nonisolated public func selectionDisabled(_ isDisabled: Bool = true) -> some View { Modified(self) }
    nonisolated public func keyboardType(_ type: UIKeyboardType) -> some View { Modified(self) }
    nonisolated public func textContentType(_ type: UITextContentType?) -> some View { Modified(self) }
    nonisolated public func textInputAutocapitalization(_ autocapitalization: TextInputAutocapitalization?) -> some View
    { Modified(self) }
    nonisolated public func autocorrectionDisabled(_ disable: Bool = true) -> some View { Modified(self) }
    nonisolated public func submitLabel(_ label: SubmitLabel) -> some View { Modified(self) }
    nonisolated public func onSubmit(of triggers: SubmitTriggers = .text, _ action: @escaping () -> Void) -> some View {
        Modified(self)
    }
    nonisolated public func focused<V: Hashable>(_ binding: FocusState<V>.Binding, equals value: V) -> some View {
        Modified(self)
    }
    nonisolated public func focused(_ condition: FocusState<Bool>.Binding) -> some View { Modified(self) }
    nonisolated public func focusable(_ isFocusable: Bool = true) -> some View { Modified(self) }
    nonisolated public func defaultFocus<V: Hashable>(_ binding: FocusState<V>.Binding, _ value: V) -> some View {
        Modified(self)
    }
    nonisolated public func searchable(
        text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey
    ) -> some View { Modified(self) }
    nonisolated public func searchable(
        text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil
    ) -> some View { Modified(self) }
    @_disfavoredOverload nonisolated public func searchable(
        text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: some StringProtocol
    ) -> some View { Modified(self) }
    nonisolated public func searchable(
        text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic,
        prompt: LocalizedStringKey
    ) -> some View { Modified(self) }
    @_disfavoredOverload nonisolated public func searchable(
        text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic,
        prompt: some StringProtocol
    ) -> some View { Modified(self) }
    nonisolated public func searchToolbarBehavior(_ behavior: SearchToolbarBehavior) -> some View { Modified(self) }
    nonisolated public func searchPresentationToolbarBehavior(_ behavior: SearchPresentationToolbarBehavior)
        -> some View
    { Modified(self) }

    // Life.
    nonisolated public func onAppear(perform action: (() -> Void)? = nil) -> some View {
        Modified(self, .appears(action ?? {}))
    }
    nonisolated public func onDisappear(perform action: (() -> Void)? = nil) -> some View { Modified(self) }
    nonisolated public func onChange<V: Equatable>(
        of value: V, initial: Bool = false, _ action: @escaping (V, V) -> Void
    ) -> some View {
        Modified(
            self,
            .watches(value, isInitial: initial, isSame: { $0 as? V == value }) { action($0 as? V ?? value, value) })
    }
    nonisolated public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping () -> Void)
        -> some View
    { Modified(self, .watches(value, isInitial: initial, isSame: { $0 as? V == value }) { _ in action() }) }
    @available(*, deprecated, message: "Use `onChange` with a two or zero parameter action closure instead.")
    @_disfavoredOverload nonisolated public func onChange<V: Equatable>(
        of value: V, perform action: @escaping (V) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func task(
        priority: TaskPriority = .userInitiated,
        @_inheritActorContext _ action: sending @escaping @isolated(any) () async -> Void
    ) -> some View { Modified(self, .starts(id: nil, isSame: { _ in true }, action)) }
    nonisolated public func task<T: Equatable>(
        id value: T, priority: TaskPriority = .userInitiated,
        @_inheritActorContext _ action: sending @escaping @isolated(any) () async -> Void
    ) -> some View { Modified(self, .starts(id: value, isSame: { $0 as? T == value }, action)) }
    nonisolated public func onReceive<P: StandInPublisher>(_ publisher: P, perform action: @escaping (P.Output) -> Void)
        -> some View
    { Modified(self) }
    nonisolated public func onOpenURL(perform action: @escaping (URL) -> Void) -> some View { Modified(self) }
    nonisolated public func onContinueUserActivity(_ type: String, perform action: @escaping (NSUserActivity) -> Void)
        -> some View
    { Modified(self) }
    nonisolated public func userActivity(
        _ type: String, isActive: Bool = true, _ update: @escaping (NSUserActivity) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func refreshable(action: @escaping @Sendable () async -> Void) -> some View { Modified(self) }
    nonisolated public func sensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T) -> some View {
        Modified(self)
    }
    nonisolated public func sensoryFeedback<T: Equatable>(
        _ feedback: SensoryFeedback, trigger: T, condition: @escaping (T, T) -> Bool
    ) -> some View { Modified(self) }
    nonisolated public func sensoryFeedback<T: Equatable>(trigger: T, _ feedback: @escaping (T, T) -> SensoryFeedback?)
        -> some View
    { Modified(self) }
    nonisolated public func persistentSystemOverlays(_ visibility: Visibility) -> some View { Modified(self) }
    nonisolated public func statusBarHidden(_ hidden: Bool = true) -> some View { Modified(self) }
    nonisolated public func handGestureShortcut(_ shortcut: HandGestureShortcut, isEnabled: Bool = true) -> some View {
        Modified(self)
    }
    nonisolated public func digitalCrownRotation<V: BinaryFloatingPoint>(
        _ binding: Binding<V>, from minValue: V, through maxValue: V, by stride: V.Stride? = nil,
        sensitivity: DigitalCrownRotationalSensitivity = .high, isContinuous: Bool = false,
        isHapticFeedbackEnabled: Bool = true
    ) -> some View where V.Stride: BinaryFloatingPoint { Modified(self) }
}
public enum ContentMode: CaseIterable, Sendable { case fit, fill }
public enum ControlSize: CaseIterable, Sendable { case mini, small, regular, large, extraLarge }
public enum Visibility: CaseIterable, Sendable { case automatic, visible, hidden }
public struct ButtonSizing: Sendable { public static let automatic = Self(), flexible = Self(), fitted = Self() }
public struct SafeAreaRegions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let container = Self(rawValue: 1), keyboard = Self(rawValue: 2), all = Self(rawValue: 3)
}
public struct ContentShapeKinds: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let interaction = Self(rawValue: 1), dragPreview = Self(rawValue: 2)
    public static let contextMenuPreview = Self(rawValue: 4), accessibility = Self(rawValue: 8)
}
public struct Glass: Equatable, Sendable {
    public static let regular = Glass(), clear = Glass(), identity = Glass()
    public func tint(_ color: Color?) -> Glass { self }
    public func interactive(_ isEnabled: Bool = true) -> Glass { self }
}
public protocol VisualEffect: Sendable {}
public struct EmptyVisualEffect: VisualEffect {}
extension VisualEffect {
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some VisualEffect { self }
    public func opacity(_ opacity: Double) -> some VisualEffect { self }
    public func scaleEffect(_ scale: CGFloat, anchor: UnitPoint = .center) -> some VisualEffect { self }
    public func blur(radius: CGFloat, opaque: Bool = false) -> some VisualEffect { self }
}
public protocol TextSelectability {}
public struct EnabledTextSelectability: TextSelectability, Sendable {}
public struct DisabledTextSelectability: TextSelectability, Sendable {}
extension TextSelectability where Self == EnabledTextSelectability { public static var enabled: Self { Self() } }
extension TextSelectability where Self == DisabledTextSelectability { public static var disabled: Self { Self() } }
public struct RedactionReasons: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let placeholder = Self(rawValue: 1), privacy = Self(rawValue: 2)
}
public struct MenuOrder: Sendable { public static let automatic = Self(), priority = Self(), fixed = Self() }
public struct MenuActionDismissBehavior: Sendable {
    public static let automatic = Self(), enabled = Self(), disabled = Self()
}
public struct TextInputAutocapitalization: Sendable {
    public static var never: Self { Self() }
    public static var words: Self { Self() }
    public static var sentences: Self { Self() }
    public static var characters: Self { Self() }
}
public struct SubmitLabel: Sendable {
    public static let done = Self(), go = Self(), send = Self(), join = Self(), search = Self(), `return` = Self(),
        next = Self()
}
public struct SubmitTriggers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let text = Self(rawValue: 1), search = Self(rawValue: 2)
}
public struct SearchFieldPlacement: Sendable {
    public static let automatic = Self(), toolbar = Self(), navigationBarDrawer = Self(), toolbarPrincipal = Self()
    public struct NavigationBarDrawerDisplayMode: Sendable { public static let automatic = Self(), always = Self() }
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self() }
}
public struct SearchToolbarBehavior: Sendable { public static let automatic = Self(), minimize = Self() }
public struct SearchPresentationToolbarBehavior: Sendable {
    public static let automatic = Self(), avoidHidingContent = Self()
}
public struct HandGestureShortcut: Hashable, Sendable { public static let primaryAction = Self() }
public enum DigitalCrownRotationalSensitivity: Sendable { case low, medium, high }
public struct SensoryFeedback: Equatable, Sendable {
    public static let success = Self(), warning = Self(), error = Self(), selection = Self(), increase = Self()
    public static let decrease = Self(), start = Self(), stop = Self(), alignment = Self(), levelChange = Self()
    public static let impact = Self()
    public enum Weight: Sendable { case light, medium, heavy }
    public enum Flexibility: Sendable { case solid, rigid, soft }
    public static func impact(weight: Weight = .medium, intensity: Double = 1) -> Self { Self() }
    public static func impact(flexibility: Flexibility, intensity: Double = 1) -> Self { Self() }
}
