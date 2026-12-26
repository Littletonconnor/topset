import Store
import SwiftUI
import Training

/// How much lighter back-offs and drops go, as what goes on the bar.
extension SetsSheet {
    /// How much lighter, in the weights each choice comes to; in percent on a lift with no weight yet.
    func sharePicker(
        _ title: LocalizedStringKey, _ value: Binding<Int>, _ options: [Int], weight: @escaping (Int) -> String?
    ) -> some View {
        let text = { (pct: Int) in weight(pct) ?? LighterWeights.share(pct) }
        return Picker(title, selection: value) {
            ForEach(LighterWeights.offered(options, keeping: value.wrappedValue, text: text), id: \.self) {
                Text(verbatim: text($0)).tag($0)
            }
        }
    }

    /// Worked out from the first working set as it stands.
    var weights: LighterWeights {
        let first = exercise.orderedSets.first { $0.type.isWork }
        return LighterWeights(topLb: first?.loadLb ?? exercise.targetLoadLb, exerciseID: exercise.exerciseID, gym: gym)
    }
}
