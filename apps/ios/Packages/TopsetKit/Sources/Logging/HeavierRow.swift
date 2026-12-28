import DesignSystem
import SwiftUI
import Training

/// "2 extra reps. Go heavier?" at the foot of the next set's card, with the
/// weight to go to. One tap raises every set left; lifting on as planned is
/// the answer no, so it asks for nothing else.
struct HeavierRow: View {
    let extra: Int
    /// How many sets go up.
    let sets: Int
    let loadLb: Double
    let take: () -> Void

    var body: some View {
        VStack(spacing: Space.s2) {
            Divider()
            SideBySide {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(extra) extra reps. Go heavier?")
                        .font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                    Text(verbatim: Self.scope(sets)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                Button(action: take) { Text(verbatim: loadLabel(loadLb)).monospacedDigit() }
                    .buttonStyle(.pillProminent)
                    .accessibilityLabel(Text("Go up to \(loadLabel(loadLb))"))
            }
            .padding(.horizontal, Space.s1)
        }
    }

    /// "For the 3 sets left".
    static func scope(_ sets: Int) -> String {
        sets == 1 ? String(localized: "For the last set") : String(localized: "For the \(sets) sets left")
    }
}

#Preview {
    HeavierRow(extra: 2, sets: 3, loadLb: 285) {}.padding()
}
