import CoreTransferable
import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// The picture as a PNG, drawn only when it is about to be sent: turning Show
/// weights off redraws the live preview, never a 1080-wide image.
struct ShareImage: Transferable, Equatable, Sendable {
    enum Failure: Error { case notDrawn }

    let moment: ShareMoment
    let scene: LinkScene
    let name: String
    let size: ShareCard.Size
    let weights: Bool

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in try await item.png() }
    }

    /// 3× the card's points: 1080 wide. Packed as a PNG off the main actor.
    @MainActor
    func png() async throws -> Data {
        let renderer = ImageRenderer(
            content: ShareCard(moment: moment, scene: scene, name: name, size: size, weights: weights)
                .environment(\.isSettled, true))
        renderer.scale = 3
        renderer.isOpaque = true
        let image = renderer.uiImage
        let packing = Task.detached(priority: .userInitiated) { image?.pngData() }
        guard let data = await packing.value else {
            Diagnostics.report(Failure.notDrawn, area: "share.card-render")
            throw Failure.notDrawn
        }
        return data
    }
}
