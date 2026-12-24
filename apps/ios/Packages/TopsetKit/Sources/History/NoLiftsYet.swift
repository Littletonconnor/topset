import DesignSystem
import SwiftUI

/// History before the first workout: the bar every lift will fill, empty, and
/// the two ways to put something on it.
struct NoLiftsYet: View {
    let onStart: () -> Void
    let onImport: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !typeSize.isAccessibilitySize {
                WeightBar(plates: [], leading: 72).frame(height: 168)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("An empty bar, for now")
                    .font(.topsetTitle3).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(
                    "Each lift you log gets its own page: a chart of the weight you lifted each time, and every workout."
                )
                .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: Space.s2) {
                    CardButton("Start a workout", systemImage: "play.fill") { onStart() }
                    CardButton("Bring your past workouts", .gray, systemImage: "square.and.arrow.down") { onImport() }
                }
                .padding(.top, Space.s2)
            }
            .padding(Space.s4)
        }
        .cardSurface()
    }
}

#Preview {
    NoLiftsYet(onStart: {}, onImport: {})
        .padding()
        .background(Palette.bg)
}
