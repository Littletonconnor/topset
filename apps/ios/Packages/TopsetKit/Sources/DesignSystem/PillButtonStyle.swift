import SwiftUI

/// The small capsule action inside a card or row: "Review", "Connect",
/// "Undo". Neutral on the control fill, or tinted blue for the one a card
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
            .foregroundStyle(prominent ? Palette.onAccentTint : Palette.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(prominent ? Palette.accentTint : Palette.fillControl, in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .padding(.vertical, (HitTarget.min - 36) / 2)
            .contentShape(.rect)
    }
}

/// The small capsule action over a picture: blue words on white, whatever the
/// hour and the appearance. A quiet one beside it, for a no, is dark words on a
/// white the picture shows through.
public struct PicturePillButtonStyle: ButtonStyle {
    private let quiet: Bool

    public init(quiet: Bool = false) {
        self.quiet = quiet
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(quiet ? Palette.ink : Palette.accentText)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(.white.opacity(quiet ? 0.84 : 1), in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .padding(.vertical, (HitTarget.min - 36) / 2)
            .contentShape(.rect)
            // The blue of light mode, which reads on white.
            .transformEnvironment(\.colorScheme) { $0 = .light }
    }
}

extension ButtonStyle where Self == PicturePillButtonStyle {
    /// A white capsule action over a picture.
    public static var pillOnPicture: PicturePillButtonStyle { PicturePillButtonStyle() }
    /// The no beside it.
    public static var quietPillOnPicture: PicturePillButtonStyle { PicturePillButtonStyle(quiet: true) }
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
    /// The capsule action tinted blue.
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
