import DesignSystem
import SwiftUI

/// The sky at the top of Body and of a measurement's page.
struct BodyHeader: View {
    let sky: BodySky
    let place: SkyPlace
    let light: TrailLight

    var body: some View {
        SkyHeader(.kit(sky.kit), place: place, light: light) {
            SkyWords(eyebrow: sky.eyebrow, title: sky.title, unit: sky.unit, detail: sky.detail)
        } ground: {
            if let now = sky.ground.first { GroundPair(now, sky.ground.dropFirst().first) }
        }
    }
}
