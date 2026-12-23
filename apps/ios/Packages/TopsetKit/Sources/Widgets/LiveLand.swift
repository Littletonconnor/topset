import DesignSystem
import SwiftUI

/// The land behind a Live Activity, at night like the rest of it, and dark
/// enough for grey words.
struct LiveLand: View {
    var body: some View {
        Landscape(light: .night).overlay(Color.black.opacity(0.42))
    }
}
