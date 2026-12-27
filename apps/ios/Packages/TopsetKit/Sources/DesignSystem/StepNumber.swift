import SwiftUI

/// A numbered step or a superset's letter, in a 26 pt circle: blue for the
/// step to do, grey for one that waits or a step in a list read top to
/// bottom. A marker, never tappable.
public struct StepNumber: View {
    private let text: String
    private let symbol: String?
    private let quiet: Bool
    private let size: CGFloat
    /// Grows with the text beside it, up to 1.6 times, so the number keeps up
    /// with Dynamic Type without crowding the row.
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    /// - Parameter quiet: grey instead of blue.
    public init(_ number: Int, quiet: Bool = false) {
        self.text = "\(number)"
        self.symbol = nil
        self.quiet = quiet
        self.size = 26
    }

    /// A superset's letter, "A". Smaller, to sit beside a lift's name.
    public init(letter: String, quiet: Bool = false, size: CGFloat = 22) {
        self.text = letter
        self.symbol = nil
        self.quiet = quiet
        self.size = size
    }

    private init(symbol: String) {
        (self.text, self.symbol, self.quiet, self.size) = ("", symbol, false, 26)
    }

    /// A flag, for the last step: how it is won.
    public static var finish: StepNumber { StepNumber(symbol: "flag.fill") }

    public var body: some View {
        let side = size * min(max(textScale, 1), 1.6)
        return (symbol.map { Text(Image(systemName: $0)) } ?? Text(verbatim: text))
            .font(.system(size: side * 0.58, weight: .bold).monospacedDigit())
            .foregroundStyle(quiet ? Palette.ink2 : Palette.onAccent)
            .frame(width: side, height: side)
            .background(quiet ? Palette.fillControl : Palette.accent, in: .circle)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        StepNumber(1)
        StepNumber(2, quiet: true)
        StepNumber(letter: "A")
    }
    .padding()
    .background(Palette.surface1)
}
