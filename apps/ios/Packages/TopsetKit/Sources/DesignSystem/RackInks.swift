import SwiftUI

/// The rack's colours at each hour. Like the rest of the scenery they are the
/// picture's own, the same in light and dark mode.
struct RackInks {
    /// Metal from its lit edge to its shaded one.
    typealias Metal = [Color]

    let sky: [Color]
    let post: Color
    let kit: Color
    /// Bars the lifter has passed.
    let past: Metal
    /// Bars still ahead.
    let ahead: Color
    let steel: Color

    /// The lifter's own bar.
    static let mine: Metal = [0x7CC0FF, 0x1E86FF, 0x0F5FCB].map { TrailLight.color($0) }

    init(_ light: TrailLight) {
        switch light {
        case .day:
            sky = light.sky
            post = TrailLight.color(0x1B3C4C)
            kit = TrailLight.color(0x0F2733)
            past = [0x4D7C8C, 0x22485A, 0x122E3B].map { TrailLight.color($0) }
            ahead = TrailLight.color(0x688E9E)
            steel = TrailLight.color(0x5E7480)
        case .dusk:
            // Darker than the usual dusk: white words go all the way down this sky.
            sky = [0x3B2A6B, 0x66347A, 0x8C3F7E, 0xA84878].map { TrailLight.color($0) }
            post = TrailLight.color(0x5B4390)
            kit = TrailLight.color(0x160E36)
            past = [0x937983, 0x594370, 0x2A1A50].map { TrailLight.color($0) }
            ahead = TrailLight.color(0x361D51)
            steel = TrailLight.color(0xC9D2E8)
        case .night:
            sky = light.sky
            post = TrailLight.color(0x5F7FBE)
            kit = TrailLight.color(0x0A1536)
            past = [0x7B8AAC, 0x3E5380, 0x14274F].map { TrailLight.color($0) }
            ahead = TrailLight.color(0x6F8CCB)
            steel = TrailLight.color(0xC9D2E8)
        }
    }
}
