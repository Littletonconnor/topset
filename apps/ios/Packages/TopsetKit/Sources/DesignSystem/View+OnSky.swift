import SwiftUI

extension View {
    /// For words and controls over the sky of a picture. The words take the
    /// ink that sky needs, and a switch, a menu or a face with colours of its
    /// own draws itself for that sky: a picture keeps its colours in light
    /// and dark mode, so the phone's setting says nothing about what is behind them.
    public func onSky(_ light: TrailLight) -> some View {
        foregroundStyle(light.ink).environment(\.colorScheme, light.scheme)
    }

    /// For a word that lands on the near hills or a meadow, where neither ink
    /// reads at every hour: white on a small piece of the ground.
    public func onGround(_ light: TrailLight) -> some View {
        foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(light.ground, in: .capsule)
    }
}

extension TrailLight {
    /// How bright the picture is, whatever the phone's setting.
    public var scheme: ColorScheme { self == .day ? .light : .dark }
}

#Preview {
    VStack(spacing: 0) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            VStack(spacing: Space.s4) {
                Picker("Show", selection: .constant(0)) {
                    Text("Trophies").tag(0)
                    Text("Records").tag(1)
                }
                .pickerStyle(.segmented)
                Text("Nobody has won yet").font(.topsetTitle1)
                Text("30 min").font(.topsetFootnote).onGround(light)
            }
            .padding(Space.s6)
            .onSky(light)
            .background { Landscape(light: light) }
        }
    }
}
