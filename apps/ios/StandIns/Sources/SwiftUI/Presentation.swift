/// What closing a sheet does, by its own button or a swipe.
nonisolated private func closing(_ isPresented: Binding<Bool>, _ onDismiss: (() -> Void)? = nil) -> () -> Void {
    {
        isPresented.wrappedValue = false
        onDismiss?()
    }
}
nonisolated private func closing<Item>(_ item: Binding<Item?>, _ onDismiss: (() -> Void)? = nil) -> () -> Void {
    {
        item.wrappedValue = nil
        onDismiss?()
    }
}

extension View {
    nonisolated public func sheet<Content: View>(
        isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        Modified(self, .shows(closing(isPresented, onDismiss)) { isPresented.wrappedValue ? content() : nil })
    }
    nonisolated public func sheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View { Modified(self, .shows(closing(item, onDismiss)) { item.wrappedValue.map { content($0) } }) }
    nonisolated public func fullScreenCover<Content: View>(
        isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        Modified(self, .shows(closing(isPresented, onDismiss)) { isPresented.wrappedValue ? content() : nil })
    }
    nonisolated public func fullScreenCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View { Modified(self, .shows(closing(item, onDismiss)) { item.wrappedValue.map { content($0) } }) }
    nonisolated public func popover<Content: View>(
        isPresented: Binding<Bool>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View { Modified(self, .shows(closing(isPresented)) { isPresented.wrappedValue ? content() : nil }) }
    nonisolated public func popover<Item: Identifiable, Content: View>(
        item: Binding<Item?>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View { Modified(self, .shows(closing(item)) { item.wrappedValue.map { content($0) } }) }
    nonisolated public func presentationDetents(_ detents: Set<PresentationDetent>) -> some View { Modified(self) }
    nonisolated public func presentationDetents(
        _ detents: Set<PresentationDetent>, selection: Binding<PresentationDetent>
    ) -> some View { Modified(self) }
    nonisolated public func presentationDragIndicator(_ visibility: Visibility) -> some View { Modified(self) }
    nonisolated public func presentationBackground<S: ShapeStyle>(_ style: S) -> some View { Modified(self) }
    nonisolated public func presentationBackgroundInteraction(_ interaction: PresentationBackgroundInteraction)
        -> some View
    { Modified(self) }
    nonisolated public func presentationCornerRadius(_ radius: CGFloat?) -> some View { Modified(self) }
    nonisolated public func presentationSizing(_ sizing: PresentationSizing) -> some View { Modified(self) }
    nonisolated public func presentationCompactAdaptation(_ adaptation: PresentationAdaptation) -> some View {
        Modified(self)
    }
    nonisolated public func presentationContentInteraction(_ behavior: PresentationContentInteraction) -> some View {
        Modified(self)
    }
    nonisolated public func interactiveDismissDisabled(_ isDisabled: Bool = true) -> some View {
        Modified(self, .holds(isDisabled))
    }
    nonisolated public func confirmationDialog<A: View>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions()])) }
    nonisolated public func confirmationDialog<A: View>(
        _ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A
    ) -> some View { Modified(self, .asks(isPresented, [title, actions()])) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions()])) }
    nonisolated public func confirmationDialog<A: View, M: View>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions(), message()])) }
    nonisolated public func confirmationDialog<A: View, M: View>(
        _ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M
    ) -> some View { Modified(self, .asks(isPresented, [title, actions(), message()])) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions(), message()])) }
    nonisolated public func confirmationDialog<A: View, T>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        presenting data: T?, @ViewBuilder actions: (T) -> A
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0)] } ?? [])) }
    nonisolated public func confirmationDialog<A: View, T>(
        _ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View { Modified(self, .asks(isPresented, data.map { [title, actions($0)] } ?? [])) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, T>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        presenting data: T?, @ViewBuilder actions: (T) -> A
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0)] } ?? [])) }
    nonisolated public func confirmationDialog<A: View, M: View, T>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0), message($0)] } ?? [])) }
    nonisolated public func confirmationDialog<A: View, M: View, T>(
        _ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?,
        @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M
    ) -> some View { Modified(self, .asks(isPresented, data.map { [title, actions($0), message($0)] } ?? [])) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, T>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic,
        presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0), message($0)] } ?? [])) }
    nonisolated public func alert<A: View>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions()])) }
    nonisolated public func alert<A: View>(_ title: Text, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A)
        -> some View
    { Modified(self, .asks(isPresented, [title, actions()])) }
    @_disfavoredOverload nonisolated public func alert<A: View>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions()])) }
    nonisolated public func alert<A: View, M: View>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions(), message()])) }
    nonisolated public func alert<A: View, M: View>(
        _ title: Text, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M
    ) -> some View { Modified(self, .asks(isPresented, [title, actions(), message()])) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View { Modified(self, .asks(isPresented, [Text(title), actions(), message()])) }
    nonisolated public func alert<A: View, M: View, T>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0), message($0)] } ?? [])) }
    nonisolated public func alert<A: View, T>(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0)] } ?? [])) }
    nonisolated public func alert<A: View, M: View, T>(
        _ title: Text, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View { Modified(self, .asks(isPresented, data.map { [title, actions($0), message($0)] } ?? [])) }
    nonisolated public func alert<A: View, T>(
        _ title: Text, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A
    ) -> some View { Modified(self, .asks(isPresented, data.map { [title, actions($0)] } ?? [])) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, T>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0), message($0)] } ?? [])) }
    @_disfavoredOverload nonisolated public func alert<A: View, T>(
        _ title: some StringProtocol, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A
    ) -> some View { Modified(self, .asks(isPresented, data.map { [Text(title), actions($0)] } ?? [])) }
    nonisolated public func contextMenu<MenuItems: View>(@ViewBuilder menuItems: () -> MenuItems) -> some View {
        Modified(self, with: [menuItems()])
    }
    nonisolated public func contextMenu<M: View, P: View>(
        @ViewBuilder menuItems: () -> M, @ViewBuilder preview: () -> P
    ) -> some View { Modified(self, with: [menuItems(), preview()]) }
    nonisolated public func swipeActions<T: View>(
        edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T
    ) -> some View { Modified(self, with: [content()]) }
    nonisolated public func swipeActionsContainer() -> some View { Modified(self) }
    nonisolated public func fileImporter(
        isPresented: Binding<Bool>, allowedContentTypes: [UTType],
        onCompletion: @escaping (Result<URL, any Error>) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func fileImporter(
        isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool,
        onCompletion: @escaping (Result<[URL], any Error>) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func fileExporter<D: FileDocument>(
        isPresented: Binding<Bool>, document: D?, contentType: UTType, defaultFilename: String? = nil,
        onCompletion: @escaping (Result<URL, any Error>) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func onDrop(of types: [UTType], delegate: any DropDelegate) -> some View { Modified(self) }
    nonisolated public func onDrop(
        of types: [UTType], isTargeted: Binding<Bool>?, perform action: @escaping ([NSItemProvider]) -> Bool
    ) -> some View { Modified(self) }
    nonisolated public func onDrag(_ data: @escaping () -> NSItemProvider) -> some View { Modified(self) }
    nonisolated public func onDrag<V: View>(_ data: @escaping () -> NSItemProvider, @ViewBuilder preview: () -> V)
        -> some View
    { Modified(self) }
    nonisolated public func draggable<T: Transferable>(_ payload: @autoclosure @escaping () -> T) -> some View {
        Modified(self)
    }
    nonisolated public func draggable<V: View, T: Transferable>(
        _ payload: @autoclosure @escaping () -> T, @ViewBuilder preview: () -> V
    ) -> some View { Modified(self) }
    // A closure without `return` gets the newer one below, whose answer is thrown away: a Mac says so.
    @_disfavoredOverload nonisolated public func dropDestination<T: Transferable>(
        for type: T.Type = T.self, action: @escaping ([T], CGPoint) -> Bool,
        isTargeted: @escaping (Bool) -> Void = { _ in }
    ) -> some View { Modified(self) }
    nonisolated public func dropDestination<T: Transferable>(
        for type: T.Type = T.self, isEnabled: Bool = true, action: @escaping ([T], DropSession) -> Void
    ) -> some View { Modified(self) }
}
public struct DropSession: Sendable { public let location = CGPoint.zero }
public enum PopoverAttachmentAnchor {
    case rect(Anchor<CGRect>.Source)
    case point(UnitPoint)
}
public struct PresentationDetent: Hashable, Sendable {
    let name: String
    public static let medium = Self(name: "medium"), large = Self(name: "large")
    public static func fraction(_ fraction: CGFloat) -> Self { Self(name: "\(fraction)") }
    public static func height(_ height: CGFloat) -> Self { Self(name: "\(height) pt") }
}
public struct PresentationBackgroundInteraction: Sendable {
    public static let automatic = Self(), enabled = Self(), disabled = Self()
    public static func enabled(upThrough detent: PresentationDetent) -> Self { Self() }
}
public struct PresentationSizing: Sendable {
    public static let automatic = Self(), page = Self(), form = Self(), fitted = Self()
}
public struct PresentationAdaptation: Sendable {
    public static let automatic = Self(), none = Self(), popover = Self(), sheet = Self()
}
public struct PresentationContentInteraction: Sendable {
    public static let automatic = Self(), resizes = Self(), scrolls = Self()
}
public struct FileDocumentReadConfiguration {
    public let contentType: UTType
    public let file: FileWrapper
}
public struct FileDocumentWriteConfiguration {
    public let contentType: UTType
    public let existingFile: FileWrapper?
}
public final class FileWrapper {
    public let regularFileContents: Data?
    public init(regularFileWithContents contents: Data) { regularFileContents = contents }
}
@preconcurrency public protocol FileDocument: Sendable {
    typealias ReadConfiguration = FileDocumentReadConfiguration
    typealias WriteConfiguration = FileDocumentWriteConfiguration
    static var readableContentTypes: [UTType] { get }
    init(configuration: ReadConfiguration) throws
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper
}
public enum DropOperation: Sendable { case cancel, forbidden, copy, move }
public struct DropProposal: Sendable { public init(operation: DropOperation) {} }
public struct DropInfo {
    public var location: CGPoint { .zero }
    public func hasItemsConforming(to types: [UTType]) -> Bool { false }
    public func itemProviders(for types: [UTType]) -> [NSItemProvider] { [] }
}
@MainActor @preconcurrency public protocol DropDelegate {
    func validateDrop(info: DropInfo) -> Bool
    func performDrop(info: DropInfo) -> Bool
    func dropEntered(info: DropInfo)
    func dropUpdated(info: DropInfo) -> DropProposal?
    func dropExited(info: DropInfo)
}
extension DropDelegate {
    public func validateDrop(info: DropInfo) -> Bool { true }
    public func dropEntered(info: DropInfo) {}
    public func dropUpdated(info: DropInfo) -> DropProposal? { nil }
    public func dropExited(info: DropInfo) {}
}
