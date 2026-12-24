import DesignSystem
import SwiftUI
import Training

/// How hard it was, in words: a class has no reps left to count.
struct EffortChoice: View {
    /// A `CardioEffort`'s raw value.
    let selected: String?
    let onPick: (String?) -> Void

    var body: some View {
        PillChoice(
            "How hard was it?", options: CardioEffort.allCases.map { .init(id: $0.rawValue, title: $0.title) },
            selected: selected, onPick: onPick)
    }
}
