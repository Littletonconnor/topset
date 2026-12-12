import SwiftUI

/// The small capsule action inside a card or row: "Review", "Connect",
/// "Undo". Neutral on the control fill, or tinted volt for the one a card
/// is about. It draws 36 pt tall and takes taps across the full 44 pt.
public struct PillButtonStyle: ButtonStyle {
    private let prominent: Bool

    public init(prominent: Bool = false) {
        self.prominent = prominent
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .semibold))
            .labelStyle(PillLabelStyle())
            .foregroundStyle(prominent ? Palette.accentText : Palette.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(prominent ? Palette.accentText.opacity(0.16) : Palette.fillControl, in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .padding(.vertical, (HitTarget.min - 36) / 2)
            .contentShape(.rect)
    }
}

/// Icon and title close together, the icon a little smaller.
private struct PillLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    /// A neutral capsule action.
    public static var pill: PillButtonStyle { PillButtonStyle() }
    /// The capsule action tinted volt.
    public static var pillProminent: PillButtonStyle { PillButtonStyle(prominent: true) }
}

#Preview {
    HStack {
        Button("Connect Apple Health", systemImage: "heart.fill") {}.buttonStyle(.pill)
        Button("Review") {}.buttonStyle(.pillProminent)
    }
    .padding()
    .background(Palette.surface1)
}
