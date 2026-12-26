import Contracts
import DesignSystem
import Store
import SwiftUI

/// How a slot's sets are done: straight, a top set then back-offs (set 1 is
/// the heaviest and the sets after it drop by a share of its weight), or
/// rest-pause, myo-reps or a drop set, each with its settings under the picker.
extension SlotEditorSheet {
    /// Shares a back-off can drop by.
    static let backOffShares = [5, 10, 15, 20]
    /// Shares each drop of a drop set can take off.
    static let dropShares = [10, 15, 20, 25, 30]

    /// The styles a slot of `sets` sets can take: back-offs need two or more.
    static func styles(sets: Int) -> [Prescription.Scheme] {
        Prescription.Scheme.allCases.filter { $0 != .topBackoff || sets > 1 }
    }

    /// A slot that can't take its style any more (no reps, or back-offs on
    /// one set) goes back to straight sets, so its line never names sets
    /// that won't happen.
    static func clearingStyle(_ slot: Prescription, takes: Bool) -> Prescription {
        if takes, styles(sets: slot.sets).contains(slot.scheme) { return slot }
        return styled(slot, .straight)
    }

    /// The slot in `scheme`, its settings at their defaults unless it had
    /// them already, and every other style's cleared.
    static func styled(_ slot: Prescription, _ scheme: Prescription.Scheme) -> Prescription {
        var next = slot
        next.scheme = scheme
        next.backoffPct = scheme == .topBackoff ? (slot.backoffPct ?? 10) : nil
        next.miniSets =
            switch scheme {
            case .restPause, .drop: slot.scheme == scheme ? (slot.miniSets ?? 2) : 2
            case .straight, .topBackoff, .myoReps: nil
            }
        next.pauseSeconds =
            switch scheme {
            case .restPause: slot.scheme == scheme ? (slot.pauseSeconds ?? 15) : 15
            case .myoReps: slot.scheme == scheme ? (slot.pauseSeconds ?? 5) : 5
            case .straight, .topBackoff, .drop: nil
            }
        next.dropPct = scheme == .drop ? (slot.dropPct ?? 20) : nil
        return next
    }

    /// Lifts with weight and reps.
    var takesStyle: Bool { takesLoad && draft.reps != nil }

    /// Whether the slot keeps the style it has.
    var keepsStyle: Bool { takesStyle && Self.styles(sets: draft.sets).contains(draft.scheme) }

    var styleSection: some View {
        Section {
            Picker("Style", selection: scheme) {
                ForEach(Self.styles(sets: draft.sets), id: \.self) { scheme in
                    Text(verbatim: PlanText.styleName(scheme)).tag(scheme)
                }
            }
            .tint(Palette.ink2)
            settings
        } footer: {
            if let pct = draft.backoffPct, draft.scheme == .topBackoff {
                Text(Self.backOffNote(sets: draft.sets, lighter: weights.backOff(pct), pct: pct))
            } else if draft.scheme != .straight {
                Text(verbatim: PlanText.styleHow(draft.scheme))
            }
        }
    }

    @ViewBuilder
    private var settings: some View {
        switch draft.scheme {
        case .straight:
            EmptyView()
        case .topBackoff:
            let weights = weights
            shares("Back-offs", backOff, Self.backOffShares) { weights.backOff($0) }
        case .restPause:
            choices("Mini sets", miniSets, Array(1...5)) { "\($0)" }
            choices("Pause", pause(15), [10, 15, 20, 30]) { "\($0) s" }
        case .myoReps:
            choices("Pause", pause(5), [3, 5, 10, 15]) { "\($0) s" }
        case .drop:
            choices("Drops", miniSets, [1, 2, 3]) { "\($0)" }
            let (weights, drops) = (weights, draft.miniSets ?? 2)
            shares(drops == 1 ? "Drop to" : "Drops to", dropShare, Self.dropShares) { weights.drops($0, count: drops) }
        }
    }

    /// What the lighter sets come to, from set 1's weight.
    private var weights: LighterWeights {
        LighterWeights(topLb: topLb, exerciseID: draft.exerciseID, gym: Profile(context: context).gym)
    }

    /// A picker of how much lighter, in the weights each choice comes to; in percent with no weight yet.
    private func shares(
        _ title: LocalizedStringKey, _ value: Binding<Int>, _ options: [Int], weight: @escaping (Int) -> String?
    ) -> some View {
        let text = { (pct: Int) in weight(pct) ?? LighterWeights.share(pct) }
        return Picker(title, selection: value) {
            ForEach(LighterWeights.offered(options, keeping: value.wrappedValue, text: text), id: \.self) {
                Text(verbatim: text($0)).tag($0)
            }
        }
        .tint(Palette.ink2)
    }

    /// "Set 1 is the heaviest. Sets 2 and 3 are 225 lb, and go up with it.", or "are 10% lighter" with no weight yet.
    static func backOffNote(sets: Int, lighter: String? = nil, pct: Int) -> String {
        let rest = (2...max(2, sets)).map(String.init).formatted(.list(type: .and))
        if let lighter {
            return sets == 2
                ? String(localized: "Set 1 is the heaviest. Set 2 is \(lighter), and goes up with it.")
                : String(localized: "Set 1 is the heaviest. Sets \(rest) are \(lighter), and go up with it.")
        }
        return sets == 2
            ? String(localized: "Set 1 is the heaviest. Set 2 is \(pct)% lighter.")
            : String(localized: "Set 1 is the heaviest. Sets \(rest) are \(pct)% lighter.")
    }

    private func choices(
        _ title: LocalizedStringKey, _ value: Binding<Int>, _ options: [Int], text: @escaping (Int) -> String
    ) -> some View {
        Picker(title, selection: value) {
            ForEach(Set(options + [value.wrappedValue]).sorted(), id: \.self) { Text(verbatim: text($0)).tag($0) }
        }
        .tint(Palette.ink2)
    }

    private var scheme: Binding<Prescription.Scheme> {
        Binding(get: { draft.scheme }, set: { scheme in draft = Self.styled(draft, scheme) })
    }

    private var backOff: Binding<Int> {
        Binding(get: { draft.backoffPct ?? 10 }, set: { draft.backoffPct = $0 })
    }

    private var miniSets: Binding<Int> {
        Binding(get: { draft.miniSets ?? 2 }, set: { draft.miniSets = $0 })
    }

    private func pause(_ fallback: Int) -> Binding<Int> {
        Binding(get: { draft.pauseSeconds ?? fallback }, set: { draft.pauseSeconds = $0 })
    }

    private var dropShare: Binding<Int> {
        Binding(get: { draft.dropPct ?? 20 }, set: { draft.dropPct = $0 })
    }
}
