import DesignSystem
import Store
import SwiftUI

/// Every ride, class or swim of a kind, from "All 15 rides".
struct CardioPiecesScreen: View {
    let exerciseID: String
    let pieces: [CardioPiece]
    /// The page of one of them.
    let page: (RunSummary) -> RunScreen
    @State private var opened: RunSummary?

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s4) {
                SceneCard(
                    exerciseID, title: Text(verbatim: SessionNoun.of(exerciseID).count(pieces.count)), size: .strip)
                CardioPieceRows(pieces: pieces, onOpen: { opened = $0 })
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: RunningWords().title(exerciseID)))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $opened) { page($0) }
    }
}
