import Activities
import DesignSystem
import SwiftUI

/// The plates the next set needs, small beside its figure, so the bar can be
/// loaded from the Lock Screen. Lifts without a bar show nothing.
struct LiveBar: View {
    let next: WorkoutActivityAttributes.NextSet?

    var body: some View {
        if let plates = next?.plates, !plates.isEmpty {
            BarGlyph(plates: plates.map { WeightPlate($0, metric: next?.plateSet == .kilograms) })
        }
    }
}
