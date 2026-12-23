import DesignSystem
import SwiftUI

/// A race small enough for its row: a line of plates each beside the words,
/// or the two faces on a stretch of trail under them. The words beside it say the same to VoiceOver.
struct RaceGlance: View {
    let race: Race

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if !typeSize.isAccessibilitySize {
            switch race.kind {
            case .workouts:
                VStack(alignment: .leading, spacing: Space.s1) {
                    ForEach([race.me, race.friend]) { side in
                        PlateCount(done: side.done, planned: side.planned, color: side.color)
                    }
                }
            case .distance:
                RacePicture(kind: .distance, sides: [race.me, race.friend], faceSize: 26)
                    .frame(height: 72)
                    .clipShape(.rect(cornerRadius: Radius.md))
            }
        }
    }
}
