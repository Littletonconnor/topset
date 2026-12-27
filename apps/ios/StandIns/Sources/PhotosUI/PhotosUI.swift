@_exported import SwiftUI

public struct PHPickerFilter: Sendable { public static let images = Self(), screenshots = Self(), videos = Self() }
public struct PhotosPickerSelectionBehavior: Sendable {
    public static let `default` = Self(), ordered = Self(), continuous = Self()
}
public struct PhotosPickerItem: Equatable, Hashable, Sendable {
    public var itemIdentifier: String? { nil }
    public var supportedContentTypes: [UTType] { [] }
    public func loadTransferable<T: Transferable>(type: T.Type) async throws -> T? { nil }
}
public struct PhotosPicker<Label: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, @ViewBuilder label: () -> Label
    ) { parts = [label()] }
    nonisolated public init(
        selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil,
        selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
        @ViewBuilder label: () -> Label
    ) { parts = [label()] }
}
extension PhotosPicker where Label == Text {
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil
    ) { parts = [Text(title)] }
    nonisolated public init(
        _ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil,
        matching filter: PHPickerFilter? = nil
    ) { parts = [Text(title)] }
}
extension View {
    nonisolated public func photosPicker(
        isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil
    ) -> some View { modifier(EmptyModifier()) }
    nonisolated public func photosPicker(
        isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil,
        selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil
    ) -> some View { modifier(EmptyModifier()) }
}
