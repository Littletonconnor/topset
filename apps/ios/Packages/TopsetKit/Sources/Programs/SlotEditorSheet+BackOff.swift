import Contracts
import DesignSystem
import SwiftUI

/// A top set, then back-offs: set 1 is the heaviest and the sets after it
/// drop by a share of its weight, which the workout fills in from set 1.
extension SlotEditorSheet {
    /// Shares a back-off can drop by.
    static let backOffShares = [5, 10, 15, 20]

    /// The shares on offer, with one an AI set that isn't among them.
    static func backOffShares(including current: Int?) -> [Int] {
        Set(backOffShares + [current].compactMap { $0 }).sorted()
    }

    /// A slot that can't take back-offs any more (one set, no reps) drops them,
    /// so its line never names back-offs that won't happen.
    static func clearingBackOffs(_ slot: Prescription, takes: Bool) -> Prescription {
        guard !takes, slot.scheme == .topBackoff || slot.backoffPct != nil else { return slot }
        var slot = slot
        slot.scheme = .straight
        slot.backoffPct = nil
        return slot
    }

    /// Lifts with weight and reps, two sets or more.
    var takesBackOffs: Bool { takesLoad && draft.reps != nil && draft.sets > 1 }

    var backOffSection: some View {
        Section {
            Toggle("Top set, then back-offs", isOn: backOffs).tint(Palette.accent)
            if backOffs.wrappedValue {
                Picker("Back-offs", selection: backOffShare) {
                    ForEach(Self.backOffShares(including: draft.backoffPct), id: \.self) {
                        Text("\($0)% lighter").tag($0)
                    }
                }
                .tint(Palette.ink2)
            }
        } footer: {
            if let pct = draft.backoffPct, draft.scheme == .topBackoff {
                Text(Self.backOffNote(sets: draft.sets, pct: pct))
            }
        }
    }

    /// "Set 1 is the heaviest. Sets 2 and 3 are 10% lighter."
    static func backOffNote(sets: Int, pct: Int) -> String {
        let rest = (2...max(2, sets)).map(String.init).formatted(.list(type: .and))
        return sets == 2
            ? String(localized: "Set 1 is the heaviest. Set 2 is \(pct)% lighter.")
            : String(localized: "Set 1 is the heaviest. Sets \(rest) are \(pct)% lighter.")
    }

    private var backOffs: Binding<Bool> {
        Binding(
            get: { draft.scheme == .topBackoff },
            set: { on in
                draft.scheme = on ? .topBackoff : .straight
                draft.backoffPct = on ? (draft.backoffPct ?? 10) : nil
            }
        )
    }

    private var backOffShare: Binding<Int> {
        Binding(get: { draft.backoffPct ?? 10 }, set: { draft.backoffPct = $0 })
    }
}
