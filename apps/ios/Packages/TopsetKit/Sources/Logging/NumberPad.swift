import DesignSystem
import SwiftUI

/// The digits on the set keypad: 1 to 9, then a decimal point for 2.5 lb
/// plates, 0 and Clear. Big keys, because hands are chalky and the phone is
/// on the floor. Delete, Next and Log sit beside it on the sheet.
struct NumberPad: View {
    enum Key: Equatable {
        case digit(Int)
        case point
        case clear

        var entryKey: SetEntry.Key? {
            switch self {
            case .digit(let digit): .digit(digit)
            case .point: .point
            case .clear: nil
            }
        }
    }

    /// False hides the decimal point, as reps are whole numbers.
    let allowsPoint: Bool
    let keyHeight: CGFloat
    let onKey: (Key) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s1 + 2), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: Space.s1 + 2) {
            ForEach(1...9, id: \.self) { digit in
                key(.digit(digit)) { Text(verbatim: "\(digit)") }
            }
            if allowsPoint {
                key(.point, plain: true) { Text(verbatim: ".") }
                    .accessibilityLabel("Point")
            } else {
                Color.clear.frame(height: keyHeight)
            }
            key(.digit(0)) { Text(verbatim: "0") }
            key(.clear, plain: true) {
                Text("Clear").font(.system(.callout, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
    }

    private func key(_ key: Key, plain: Bool = false, @ViewBuilder label: () -> some View) -> some View {
        Button {
            onKey(key)
        } label: {
            label()
                .font(.system(.title, weight: .regular))
                .foregroundStyle(plain ? Palette.ink2 : Palette.ink)
                .frame(maxWidth: .infinity, minHeight: keyHeight)
                .background(plain ? Color.clear : Palette.surface1, in: .rect(cornerRadius: Radius.sm))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
