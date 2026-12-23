import CoreTransferable
import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// The full bar as a PNG, drawn only when the share sheet asks for it. The
/// plates carry first names; nothing else says who was in it.
struct FullBarImage: Transferable, Sendable {
    enum Failure: Error { case notDrawn }

    let full: FullBar

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in try await item.png() }
    }

    /// 1080 wide.
    @MainActor
    func png() throws -> Data {
        let renderer = ImageRenderer(
            content: FullBarPicture(full: full)
                .padding(.vertical, Space.s6)
                .frame(width: 360)
                .background(Palette.bg)
                .environment(\.colorScheme, .dark))
        renderer.scale = 3
        guard let data = renderer.uiImage?.pngData() else {
            Diagnostics.report(Failure.notDrawn, area: "share.bar-render")
            throw Failure.notDrawn
        }
        return data
    }
}
