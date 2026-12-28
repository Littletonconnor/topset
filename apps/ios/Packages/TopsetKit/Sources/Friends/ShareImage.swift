import CoreTransferable
import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// The picture as a PNG, drawn only when the share sheet asks for it: choosing a
/// size, colour or Show weights redraws the live preview, never a 1080-wide
/// image on the main actor.
struct ShareImage: Transferable, Sendable {
    enum Failure: Error { case notDrawn }

    let moment: ShareMoment
    let name: String
    let size: ShareCard.Size
    let background: ShareCard.Background
    let weights: Bool

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in try await item.png() }
    }

    /// 3× the card's points: 1080 wide.
    @MainActor
    func png() throws -> Data {
        let renderer = ImageRenderer(
            content: ShareCard(moment: moment, name: name, size: size, background: background, weights: weights)
                .environment(\.isSettled, true))
        renderer.scale = 3
        guard let data = renderer.uiImage?.pngData() else {
            Diagnostics.report(Failure.notDrawn, area: "share.card-render")
            throw Failure.notDrawn
        }
        return data
    }
}
