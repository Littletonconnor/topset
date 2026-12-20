import DesignSystem
import SwiftUI

/// The club goal's number pad, laid out like the Phone app's: 1 to 9 with their letters, then 0 and
/// delete. Whole numbers only, so there is no point key. Each key taps lightly.
struct ClubGoalKeypad: View {
    let type: (Int) -> Void
    let delete: () -> Void

    @State private var taps = 0
    @ScaledMetric(relativeTo: .title) private var keyHeight: CGFloat = 52

    private static let letters: [Int: String] = [
        2: "ABC", 3: "DEF", 4: "GHI", 5: "JKL", 6: "MNO", 7: "PQRS", 8: "TUV", 9: "WXYZ",
    ]

    var body: some View {
        Grid(horizontalSpacing: Space.s2, verticalSpacing: Space.s2) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(1...3, id: \.self) { column in
                        digit(row * 3 + column)
                    }
                }
            }
            GridRow {
                Color.clear.frame(height: keyHeight)
                digit(0)
                Button {
                    taps += 1
                    delete()
                } label: {
                    Image(systemName: "delete.left").font(.title3)
                        .foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: keyHeight, maxHeight: keyHeight)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .buttonRepeatBehavior(.enabled)
                .accessibilityLabel("Delete")
            }
        }
        .cue(.lightTap, trigger: taps)
    }

    private func digit(_ number: Int) -> some View {
        Button {
            taps += 1
            type(number)
        } label: {
            VStack(spacing: 0) {
                Text(verbatim: "\(number)").font(.topsetKey)
                if let letters = Self.letters[number] {
                    Text(verbatim: letters).font(.topsetKeyLetters).tracking(2)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, minHeight: keyHeight, maxHeight: keyHeight)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.sm))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
