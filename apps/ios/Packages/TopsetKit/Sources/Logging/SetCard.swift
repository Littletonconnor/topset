import DesignSystem
import Store
import SwiftUI
import Training

/// The set you're on, big enough to read from the bench: "Set 2 of 4", the
/// target, then weight and reps you tap to type, and the plates per side.
struct SetCard: View {
    let set: WorkoutSet
    /// "Set 2 of 4", or "Warm-up".
    let label: String
    /// "Target 4–6 reps @ 8".
    let target: String?
    /// The plates line for a barbell, or the effort hint for an RPE set.
    let hint: String?
    let loadsWeight: Bool
    let timed: Bool
    let onEdit: (SetEntry.Field) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: label)
                    .font(.topsetLabel).textCase(.uppercase).tracking(0.8)
                    .foregroundStyle(Palette.accentText)
                Spacer(minLength: Space.s2)
                if let target {
                    Text(verbatim: target).font(.topsetFootnote.weight(.medium)).foregroundStyle(Palette.ink2)
                }
            }
            HStack(spacing: Space.s2) {
                if loadsWeight {
                    field("Weight", value: set.loadLb.map(poundsText), unit: "lb", field: .weight)
                }
                field(timed ? "Seconds" : "Reps", value: set.reps.map(String.init), unit: nil, field: .reps)
            }
            if let hint {
                Text(verbatim: hint).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    private func field(_ title: LocalizedStringKey, value: String?, unit: String?, field: SetEntry.Field) -> some View {
        Button {
            onEdit(field)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: value ?? "–")
                        .numberStyle(.hero)
                        .fontDesign(.rounded)
                        .foregroundStyle(value == nil ? Palette.ink3 : Palette.ink)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    if let unit {
                        Text(verbatim: unit).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: (value ?? "empty") + (unit.map { " \($0)" } ?? "")))
        .accessibilityHint(Text("Opens the number pad"))
    }
}

/// The card once every set of the exercise is logged: a volt tick, the
/// sets done and the top set, with Best yet when it beat your best.
struct DoneCard: View {
    let name: String
    let sets: Int
    let topSet: String?
    let isBest: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Image(systemName: "checkmark")
                .font(.title3.weight(.bold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: 44, height: 44)
                .background(Palette.accent, in: .circle)
                .accessibilityHidden(true)
            Text(verbatim: "\(name) done").font(.topsetTitle2).foregroundStyle(Palette.ink)
            HStack(spacing: Space.s2) {
                Text(verbatim: detail).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                if isBest { Badge(verbatim: String(localized: "Best yet"), prominent: true) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s5)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    private var detail: String {
        let count = sets == 1 ? "1 set" : "\(sets) sets"
        return [count, topSet.map { "top set \($0)" }].compactMap { $0 }.joined(separator: " · ")
    }
}
