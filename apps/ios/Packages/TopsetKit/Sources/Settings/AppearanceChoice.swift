import DesignSystem
import Store
import SwiftUI

/// One appearance as a small picture of the app in it, its name, and a
/// check circle. Automatic is half light, half dark.
struct AppearanceChoice: View {
    let appearance: Preferences.Appearance
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 10) {
                picture
                    .frame(width: 84, height: 150)
                    .clipShape(.rect(cornerRadius: Radius.md))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.separator, lineWidth: 1)
                    }
                    .padding(Space.s1)
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: Radius.md + Space.s1)
                                .strokeBorder(Palette.accentText, lineWidth: 3)
                        }
                    }
                Text(appearance.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    // Three share the row, so all three stop growing at one size.
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .inFixedShape()
                check
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var picture: some View {
        switch appearance {
        case .dark: MiniScreen().environment(\.colorScheme, .dark)
        case .light: MiniScreen().environment(\.colorScheme, .light)
        case .system:
            MiniScreen().environment(\.colorScheme, .light)
                .overlay {
                    MiniScreen().environment(\.colorScheme, .dark)
                        .mask(alignment: .trailing) { Rectangle().frame(width: 42) }
                }
        }
    }

    private var check: some View {
        ZStack {
            if isSelected {
                Circle().fill(Palette.accent)
                Image(systemName: "checkmark").font(.caption2.weight(.bold)).inFixedShape()
                    .foregroundStyle(Palette.onAccent)
            } else {
                Circle().strokeBorder(Palette.ink3, lineWidth: 1.5)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

/// Today in small: the day's lift in the landscape, by day in light and by
/// night in dark, a card and the blue action.
private struct MiniScreen: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let card = scheme == .dark ? Palette.surface2 : Palette.surface1
        VStack(alignment: .leading, spacing: 6) {
            Capsule().fill(Palette.ink).frame(width: 40, height: 8)
            LiftScene("back-squat", light: scheme == .dark ? .night : .day)
                .frame(height: 58)
                .clipShape(.rect(cornerRadius: 7))
            RoundedRectangle(cornerRadius: 7).fill(card).frame(height: 22)
            Spacer(minLength: 0)
            Capsule().fill(Palette.accent).frame(height: 16)
        }
        .padding(EdgeInsets(top: 22, leading: Space.s2, bottom: Space.s2, trailing: Space.s2))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.bg)
    }
}
