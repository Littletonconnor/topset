import Contracts
import DesignSystem
import SwiftUI
import Training

/// The time a hold aims for, or the distance a carry or piece of cardio
/// covers, typed as a range in the slot editor. Nothing for a lift in reps.
struct MeasureRows: View {
    @Binding var target: LoadTarget
    /// Yards, miles or metres, as the exercise reads distance.
    let scale: DistanceUnit

    var body: some View {
        switch target {
        case .time(let seconds, let most, let load):
            NumberField(
                "Hold from",
                count: Binding(
                    get: { seconds },
                    set: { low in target = .time(seconds: low, maxSeconds: max(low, most ?? low), loadLb: load) }),
                unit: "s", in: 5...600)
            NumberField(
                "Hold to",
                count: Binding(
                    get: { most ?? seconds },
                    set: { high in target = .time(seconds: min(seconds, high), maxSeconds: high, loadLb: load) }),
                unit: "s", in: 5...600)
        case .distance(let metres, let most, let load, let seconds):
            NumberField(
                "Distance from",
                value: Binding(
                    get: { metres },
                    set: { low in
                        target = .distance(
                            meters: low, maxMeters: max(low, most ?? low), loadLb: load, seconds: seconds)
                    }),
                unit: symbol.rawValue, scale: 1 / symbol.metres, in: 1...100_000)
            NumberField(
                "Distance to",
                value: Binding(
                    get: { most ?? metres },
                    set: { high in
                        target = .distance(meters: min(metres, high), maxMeters: high, loadLb: load, seconds: seconds)
                    }),
                unit: symbol.rawValue, scale: 1 / symbol.metres, in: 1...100_000)
        default:
            EmptyView()
        }
    }

    private var symbol: DistanceSymbol { scale.symbol() }
}
