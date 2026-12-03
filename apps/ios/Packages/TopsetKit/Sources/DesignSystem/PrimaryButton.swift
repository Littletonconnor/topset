import SwiftUI

/// The one volt action on a screen (Start workout, Log set, Accept): the
/// system's prominent Liquid Glass button, tinted volt, full width and
/// `HitTarget.primary` tall. Use it once per screen, in the bottom third.
public struct PrimaryButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    public init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(.topsetHeadline)
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity, minHeight: HitTarget.primary)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.roundedRectangle(radius: Radius.xl))
        .tint(Palette.accent)
    }
}

#Preview {
    VStack {
        Spacer()
        PrimaryButton("Start workout") {}
            .padding(Space.s4)
    }
    .background(Palette.bg)
}
