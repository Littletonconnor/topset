import DesignSystem
import Store
import SwiftUI
import Training

/// One set to edit: its number, then a box for each number it keeps. The
/// focused box is ringed and shows what the keypad has typed.
struct EditSetRow: View {
    let set: WorkoutSet
    /// The lift's sets, to hold a weight that looks mistyped against.
    let sets: [WorkoutSet]
    let label: String
    let columns: SetColumns
    let asksRPE: Bool
    let typing: SetTyping?
    let onEdit: (SetEntry.Field) -> Void

    @Environment(\.effortScale) private var effort
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            boxes
            if set.loadInDoubt { LoadQuestion(set: set, sets: sets).padding(.bottom, Space.s2) }
        }
    }

    private var boxes: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2))
            : AnyLayout(HStackLayout(spacing: Space.s2))
        return layout {
            SetBadge(label: label)
            ForEach(columns.columns, id: \.self) { column in
                let field = SetEntry.Field(column)
                box(columns.title(column), typing?.entry.display(field) ?? columns.text(column, of: set.input), field)
            }
            if asksRPE {
                box(effort.title, typing?.entry.rpe.map(effort.value) ?? (typing == nil ? own : ""), .rpe)
            }
        }
        .padding(.vertical, Space.s1)
    }

    private var own: String { self.set.rpe.map(effort.value) ?? "" }

    private func box(_ title: String, _ value: String, _ field: SetEntry.Field) -> some View {
        let focused = typing?.field == field
        let shown = value.isEmpty ? "–" : value
        return Button {
            onEdit(field)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: shown).font(.topsetHeadline).monospacedDigit()
                    .foregroundStyle(shown == "–" ? Palette.ink2 : Palette.ink)
                Text(verbatim: title).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, Space.s2)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            .overlay {
                if focused { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Palette.accentText, lineWidth: 2) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(title) \(shown)"))
        .accessibilityHint(Text("Type to change"))
        .accessibilityAddTraits(focused ? .isSelected : [])
    }
}
