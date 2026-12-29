public struct ButtonRole: Equatable, Sendable {
    let name: String
    public static let destructive = Self(name: "destructive"), cancel = Self(name: "cancel")
    public static let confirm = Self(name: "confirm"), close = Self(name: "close")
}
public struct Button<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
    let action: () -> Void
    public func read(by reader: ScreenReading, at place: String) { reader.saw(button: parts, action, at: place) }

    public init(action: @escaping () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        parts = [label()]
    }
    public init(role: ButtonRole?, action: @escaping () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        parts = [label()]
    }
}
extension Button where Label == Text {
    public init(_ title: LocalizedStringKey, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.action = action
        parts = [Text(title)]
    }
    @_disfavoredOverload public init(
        _ title: some StringProtocol, role: ButtonRole? = nil, action: @escaping () -> Void
    ) {
        self.action = action
        parts = [Text(title)]
    }
}
extension Button where Label == DefaultButtonLabel {
    public init(role: ButtonRole, action: @escaping () -> Void) {
        self.action = action
        parts = [Text(verbatim: role.name)]
    }
}
public struct DefaultButtonLabel: PrimitiveView {}
extension Button where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, role: ButtonRole? = nil, action: @escaping () -> Void)
    {
        self.action = action
        parts = [Text(title)]
    }
    @_disfavoredOverload public init(
        _ title: some StringProtocol, systemImage: String, role: ButtonRole? = nil, action: @escaping () -> Void
    ) {
        self.action = action
        parts = [Text(title)]
    }
}
public struct ButtonStyleConfiguration {
    public struct Label: PrimitiveView {}
    public let role: ButtonRole?
    public let label: Label
    public let isPressed: Bool
}
extension Button where Label == PrimitiveButtonStyleConfiguration.Label {
    public init(_ configuration: PrimitiveButtonStyleConfiguration) { action = configuration.trigger }
}
public struct PrimitiveButtonStyleConfiguration {
    public struct Label: PrimitiveView {}
    public let role: ButtonRole?
    public let label: Label
    public func trigger() {}
}
@MainActor @preconcurrency public protocol ButtonStyle {
    associatedtype Body: View
    typealias Configuration = ButtonStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
@MainActor @preconcurrency public protocol PrimitiveButtonStyle {
    associatedtype Body: View
    typealias Configuration = PrimitiveButtonStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct SystemButtonStyle: PrimitiveButtonStyle {
    nonisolated init() {}
    public func makeBody(configuration: Configuration) -> some View { EmptyView() }
}
extension PrimitiveButtonStyle where Self == SystemButtonStyle {
    public static var automatic: Self { Self() }
    public static var plain: Self { Self() }
    public static var bordered: Self { Self() }
    public static var borderless: Self { Self() }
    public static var borderedProminent: Self { Self() }
    public static var glass: Self { Self() }
    public static var glassProminent: Self { Self() }
}
public struct ButtonBorderShape: Equatable, Sendable {
    public static let automatic = Self(), capsule = Self(), circle = Self(), roundedRectangle = Self()
    public static func roundedRectangle(radius: CGFloat) -> Self { Self() }
}
public struct ButtonRepeatBehavior: Hashable, Sendable {
    public static let automatic = Self(), enabled = Self(), disabled = Self()
}
public struct EditButton: PrimitiveView { public init() {} }
public struct RenameButton: PrimitiveView { public init() {} }

public struct Label<Title, Icon> {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
}
extension Label: View, PrimitiveView where Title: View, Icon: View {
    public typealias Body = Never
    nonisolated public init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon) {
        parts = [title(), icon()]
    }
}
extension Label where Title == Text, Icon == Image {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String) { parts = [Text(title)] }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, systemImage: String) {
        parts = [Text(title)]
    }
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage: String) {
        parts = [Text(title)]
    }
    nonisolated public init(_ title: LocalizedStringKey, image: String) { parts = [Text(title)] }
}
public struct LabelStyleConfiguration {
    public struct Title: PrimitiveView {}
    public struct Icon: PrimitiveView {}
    public var title: Title { Title() }
    public var icon: Icon { Icon() }
}
@MainActor @preconcurrency public protocol LabelStyle {
    associatedtype Body: View
    typealias Configuration = LabelStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct SystemLabelStyle: LabelStyle {
    nonisolated init() {}
    public func makeBody(configuration: Configuration) -> some View { EmptyView() }
}
extension LabelStyle where Self == SystemLabelStyle {
    public static var automatic: Self { Self() }
    public static var iconOnly: Self { Self() }
    public static var titleOnly: Self { Self() }
    public static var titleAndIcon: Self { Self() }
}

public struct Link<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    public init(destination: URL, @ViewBuilder label: () -> Label) { parts = [label()] }
}
extension Link where Label == Text {
    public init(_ title: LocalizedStringKey, destination: URL) { parts = [Text(title)] }
    @_disfavoredOverload public init(_ title: some StringProtocol, destination: URL) { parts = [Text(title)] }
}
public struct Menu<Label: View, Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        parts = [content(), label()]
    }
    nonisolated public init(
        @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, primaryAction: @escaping () -> Void
    ) { parts = [content(), label()] }
}
extension Menu where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, systemImage: String, @ViewBuilder content: () -> Content
    ) { parts = [Text(title), content()] }
}
public struct Toggle<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
    nonisolated(unsafe) private var flip: () -> Void = {}
    public func read(by reader: ScreenReading, at place: String) { reader.saw(button: parts, flip, at: place) }

    nonisolated public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {
        parts = [label()]
        flip = { isOn.wrappedValue.toggle() }
    }
}
extension Toggle where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, isOn: Binding<Bool>) {
        parts = [Text(title)]
        flip = { isOn.wrappedValue.toggle() }
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, isOn: Binding<Bool>) {
        parts = [Text(title)]
        flip = { isOn.wrappedValue.toggle() }
    }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, isOn: Binding<Bool>) {
        parts = [Text(title)]
        flip = { isOn.wrappedValue.toggle() }
    }
}
public struct SystemStyle: Sendable {}
public protocol PickerStyle {}
public protocol ToggleStyle {}
public protocol DatePickerStyle {}
public protocol ListStyle {}
public protocol TabViewStyle {}
public protocol TextFieldStyle {}
public protocol ProgressViewStyle {}
public protocol IndexViewStyle {}
public protocol MenuStyle {}
public protocol GroupBoxStyle {}
extension SystemStyle: PickerStyle, ToggleStyle, DatePickerStyle, ListStyle, TabViewStyle, TextFieldStyle,
    ProgressViewStyle, MenuStyle
{}
extension PickerStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var segmented: Self { Self() }
    public static var menu: Self { Self() }
    public static var inline: Self { Self() }
    public static var wheel: Self { Self() }
    public static var navigationLink: Self { Self() }
    public static var palette: Self { Self() }
}
extension ToggleStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var `switch`: Self { Self() }
    public static var button: Self { Self() }
}
extension DatePickerStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var compact: Self { Self() }
    public static var graphical: Self { Self() }
    public static var wheel: Self { Self() }
}
extension ListStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var plain: Self { Self() }
    public static var grouped: Self { Self() }
    public static var inset: Self { Self() }
    public static var insetGrouped: Self { Self() }
    public static var carousel: Self { Self() }
}
extension TabViewStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var page: Self { Self() }
    public static var verticalPage: Self { Self() }
    public static func page(indexDisplayMode: PageIndexDisplayMode) -> Self { Self() }
}
public enum PageIndexDisplayMode: Sendable { case automatic, always, never }
extension TextFieldStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var plain: Self { Self() }
    public static var roundedBorder: Self { Self() }
}
extension ProgressViewStyle where Self == SystemStyle {
    public static var automatic: Self { Self() }
    public static var linear: Self { Self() }
    public static var circular: Self { Self() }
}

public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label
    ) { parts = [content(), label()] }
}
extension Picker where Label == Text {
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content
    ) { parts = [Text(title), content()] }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content
    ) { parts = [Text(title), content()] }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    nonisolated public init(
        _ title: LocalizedStringKey, systemImage: String, selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) { parts = [Text(title), content()] }
}
public struct DatePickerComponents: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let hourAndMinute = Self(rawValue: 1), date = Self(rawValue: 2)
}
public struct DatePicker<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) { parts = [label()] }
    nonisolated public init(
        selection: Binding<Date>, in range: ClosedRange<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label
    ) { parts = [label()] }
    nonisolated public init(
        selection: Binding<Date>, in range: PartialRangeFrom<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label
    ) { parts = [label()] }
    nonisolated public init(
        selection: Binding<Date>, in range: PartialRangeThrough<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label
    ) { parts = [label()] }
}
extension DatePicker where Label == Text {
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date]
    ) { parts = [Text(title)] }
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<Date>, in range: ClosedRange<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date]
    ) { parts = [Text(title)] }
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeFrom<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date]
    ) { parts = [Text(title)] }
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeThrough<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date]
    ) { parts = [Text(title)] }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, selection: Binding<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date]
    ) { parts = [Text(title)] }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, selection: Binding<Date>, in range: ClosedRange<Date>,
        displayedComponents: DatePickerComponents = [.hourAndMinute, .date]
    ) { parts = [Text(title)] }
}
public struct Stepper<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
    nonisolated(unsafe) private var up: () -> Void = {}
    public func read(by reader: ScreenReading, at place: String) { reader.saw(button: parts, up, at: place) }

    nonisolated public init(
        @ViewBuilder label: () -> Label, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        parts = [label()]
        up = onIncrement ?? {}
    }
    nonisolated public init<V: Strideable>(
        value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        parts = [label()]
        up = { value.wrappedValue = min(value.wrappedValue.advanced(by: step), bounds.upperBound) }
    }
}
extension Stepper where Label == Text {
    nonisolated public init<V: Strideable>(
        _ title: LocalizedStringKey, value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        parts = [Text(title)]
        up = { value.wrappedValue = min(value.wrappedValue.advanced(by: step), bounds.upperBound) }
    }
    @_disfavoredOverload nonisolated public init<V: Strideable>(
        _ title: some StringProtocol, value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        parts = [Text(title)]
        up = { value.wrappedValue = min(value.wrappedValue.advanced(by: step), bounds.upperBound) }
    }
}
public struct Slider<Label: View, ValueLabel: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init<V: BinaryFloatingPoint>(
        value: Binding<V>, in bounds: ClosedRange<V> = 0...1, onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V.Stride: BinaryFloatingPoint, Label == EmptyView, ValueLabel == EmptyView {}
    nonisolated public init<V: BinaryFloatingPoint>(
        value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V.Stride: BinaryFloatingPoint, Label == EmptyView, ValueLabel == EmptyView {}
    nonisolated public init<V: BinaryFloatingPoint>(
        value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V.Stride: BinaryFloatingPoint, ValueLabel == EmptyView { parts = [label()] }
}
public struct TextField<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
    nonisolated(unsafe) private var type: (String) -> Void = { _ in }
    public func read(by reader: ScreenReading, at place: String) { reader.saw(field: parts, type, at: place) }

    nonisolated public init(
        text: Binding<String>, prompt: Text? = nil, axis: Axis = .horizontal, @ViewBuilder label: () -> Label
    ) {
        parts = [label()]
        type = { text.wrappedValue = $0 }
    }
}
extension TextField where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, text: Binding<String>) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    nonisolated public init(_ title: LocalizedStringKey, text: Binding<String>, prompt: Text?) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    nonisolated public init(_ title: LocalizedStringKey, text: Binding<String>, axis: Axis) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    nonisolated public init(_ title: LocalizedStringKey, text: Binding<String>, prompt: Text?, axis: Axis) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, text: Binding<String>) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, text: Binding<String>, prompt: Text?) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, text: Binding<String>, axis: Axis) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, text: Binding<String>, prompt: Text?, axis: Axis
    ) {
        parts = [Text(title)]
        type = { text.wrappedValue = $0 }
    }
    nonisolated public init<F: ParseableFormatStyle>(
        _ title: LocalizedStringKey, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil
    ) where F.FormatOutput == String {
        parts = [Text(title)]
        type = { typed in
            if let parsed = try? format.parseStrategy.parse(typed) { value.wrappedValue = parsed }
        }
    }
    nonisolated public init<F: ParseableFormatStyle>(
        _ title: LocalizedStringKey, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil
    ) where F.FormatOutput == String {
        parts = [Text(title)]
        type = { typed in
            if let parsed = try? format.parseStrategy.parse(typed) { value.wrappedValue = parsed }
        }
    }
}
public struct SecureField<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(_ title: LocalizedStringKey, text: Binding<String>) where Label == Text {
        parts = [Text(title)]
    }
}
public struct TextEditor: PrimitiveView { nonisolated public init(text: Binding<String>) {} }
public struct ProgressView<Label: View, CurrentValueLabel: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init() where Label == EmptyView, CurrentValueLabel == EmptyView {}
    nonisolated public init<V: BinaryFloatingPoint>(value: V?, total: V = 1.0)
    where Label == EmptyView, CurrentValueLabel == EmptyView {}
    nonisolated public init(
        timerInterval: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> CurrentValueLabel
    ) { parts = [label(), currentValueLabel()] }
    nonisolated public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true)
    where Label == EmptyView, CurrentValueLabel == EmptyView {}
}
public struct Gauge<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init<V: BinaryFloatingPoint>(
        value: V, in bounds: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label
    ) { parts = [label()] }
}
public struct AsyncImage<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(url: URL?, scale: CGFloat = 1) where Content == Image {}
    nonisolated public init<I: View, P: View>(
        url: URL?, scale: CGFloat = 1, @ViewBuilder content: @escaping (Image) -> I,
        @ViewBuilder placeholder: @escaping () -> P
    ) where Content == _ConditionalContent<I, P> { parts = [placeholder()] }
}
public struct SharePreview<Image, Icon> {}
extension SharePreview where Image: Transferable, Icon == Never {
    public init(_ title: Text, image: Image) {}
    public init(_ title: LocalizedStringKey, image: Image) {}
    @_disfavoredOverload public init(_ title: some StringProtocol, image: Image) {}
}
extension SharePreview where Image == Never, Icon == Never {
    public init(_ title: Text) {}
    public init(_ title: LocalizedStringKey) {}
    @_disfavoredOverload public init(_ title: some StringProtocol) {}
}
/// Hands over the clipboard's text, as Apple's does; other types come back empty.
public struct PasteButton: PrimitiveView {
    nonisolated(unsafe) private var paste: () -> Void = {}
    public func read(by reader: ScreenReading, at place: String) {
        reader.saw(button: [Text("Paste")], paste, at: place)
    }
    nonisolated public init<T: Transferable>(payloadType: T.Type, onPaste: @escaping ([T]) -> Void) {
        paste = { onPaste([UIPasteboard.general.string as? T].compactMap(\.self)) }
    }
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Data == [URL], Label == DefaultShareLinkLabel {
    nonisolated public init(item: URL, subject: Text? = nil, message: Text? = nil) {}
}
public struct DefaultShareLinkLabel: PrimitiveView {}
public struct ShareLink<Data, PreviewImage, PreviewIcon, Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Data == [URL] {
    nonisolated public init(item: URL, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) {
        parts = [label()]
    }
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Data == [String] {
    nonisolated public init(item: String, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) {
        parts = [label()]
    }
}
extension ShareLink {
    nonisolated public init<I: Transferable>(
        item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>,
        @ViewBuilder label: () -> Label
    ) where Data == [I] { parts = [label()] }
}
