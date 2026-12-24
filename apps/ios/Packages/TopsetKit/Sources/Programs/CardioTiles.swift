import DesignSystem
import Store
import SwiftUI
import Training

/// The Train tab's cardio: the lifter's last two kinds as pictures. A tap
/// starts one after a 3-2-1; every other kind is behind All cardio.
struct CardioTiles: View {
    let onStart: (CardioActivity) -> Void
    /// Changes when a kind is chosen anywhere, so the pair follows.
    @AppStorage(CardioMemory.key) private var saved: Data?
    @State private var kinds = CardioChoices().latestTwo

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ForEach(kinds) { kind in
                SceneTile(kind.title, detail: kind.line, exerciseID: kind.exerciseID) { onStart(kind) }
                    .accessibilityHint("Starts after three seconds")
            }
        }
        .onChange(of: saved, initial: true) { kinds = CardioMemory().choices.latestTwo }
    }
}

#Preview {
    CardioTiles { _ in }
        .padding()
        .background(Palette.bg)
}
