import Contracts
import DesignSystem
import SwiftUI

/// Whether the program builds week to week: effort climbs about one RPE
/// point toward the deload, and a muscle gets a set more once every lift
/// for it hit its target. Off, every week runs as written.
struct RampToggle: View {
    @Binding var plan: ProgramSpec

    var body: some View {
        Toggle(isOn: $plan.ramp) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Build week to week")
                Text("Effort climbs toward the deload, and a muscle gets a set more after you hit its targets.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
        }
    }
}
