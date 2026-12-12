import DesignSystem
import SwiftUI

/// A barbell seen from the side, loaded to a weight: 45s in blue, smaller
/// plates in ink, mirrored on both sleeves. One picture of the lifter's
/// estimated max, read by VoiceOver as the plates a side.
struct LoadedBar: View {
    let load: PlateLoad

    var body: some View {
        HStack(spacing: 0) {
            shaft
            sleeve(mirrored: true)
            Rectangle().fill(Palette.ink3).frame(minWidth: 24, maxWidth: 120).frame(height: 6)
            sleeve(mirrored: false)
            shaft
        }
        .frame(maxWidth: .infinity)
        .frame(height: 92)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "\(load.spoken), on a 45 lb bar"))
    }

    private var shaft: some View {
        Rectangle().fill(Palette.ink3).frame(minWidth: 4, maxWidth: .infinity).frame(height: 6)
    }

    /// Collar, then plates heaviest at the collar.
    private func sleeve(mirrored: Bool) -> some View {
        let plates = mirrored ? load.perSide.reversed() : load.perSide
        return HStack(spacing: 1.5) {
            if !mirrored { collar }
            ForEach(Array(plates.enumerated()), id: \.offset) { _, plate in
                let size = Self.size(plate)
                RoundedRectangle(cornerRadius: 3)
                    .fill(plate == 45 ? Palette.accent : Palette.ink)
                    .frame(width: size.width, height: size.height)
            }
            if mirrored { collar }
        }
    }

    private var collar: some View {
        RoundedRectangle(cornerRadius: 2).fill(Palette.ink2).frame(width: 8, height: 18)
    }

    /// Thickness and height in points, so plate sizes read at a glance.
    static func size(_ plate: Double) -> CGSize {
        switch plate {
        case 45: CGSize(width: 17, height: 86)
        case 35: CGSize(width: 15, height: 74)
        case 25: CGSize(width: 13, height: 60)
        case 10: CGSize(width: 10, height: 44)
        case 5: CGSize(width: 8, height: 34)
        default: CGSize(width: 6, height: 26)
        }
    }
}

#Preview {
    VStack(spacing: Space.s6) {
        LoadedBar(load: PlateLoad(292))
        LoadedBar(load: PlateLoad(135))
        LoadedBar(load: PlateLoad(45))
    }
    .padding()
    .background(Palette.surface1)
}
