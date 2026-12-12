import DesignSystem
import SwiftUI

/// Rejecting a draft asks once, in a sheet, and offers a reason the AI reads
/// the next time it looks at your training: a chip, a line of your own, or nothing.
struct RejectSheet: View {
    let authorName: String
    let onReject: (String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var chosen: String?
    @State private var note = ""
    @FocusState private var typing: Bool

    static let reasons = ["Too much volume", "Keep my exercises", "Not this block", "Too heavy", "Too light"]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("Reject \(authorName)'s draft?").font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(
                    "Your program stays as it is. \(authorName) sees your reason the next time it reads your training."
                )
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Why? Optional").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                FlowChips(items: Self.reasons, chosen: $chosen)
            }
            TextField("Add a note for \(authorName)", text: $note, axis: .vertical)
                .lineLimit(1...3)
                .focused($typing)
                .padding(.horizontal, Space.s4)
                .frame(minHeight: HitTarget.min)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
            VStack(spacing: Space.s1) {
                Button(role: .destructive) {
                    onReject(reason)
                } label: {
                    Text("Reject").font(.topsetHeadline).frame(maxWidth: .infinity, minHeight: HitTarget.gym)
                }
                .buttonStyle(.glassProminent)
                .tint(Palette.alert)
                Button("Cancel") { dismiss() }
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s6)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// The chip and the note together: "Too much volume. Keep the rows."
    private var reason: String? {
        let typed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = [chosen, typed.isEmpty ? nil : typed].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ". ")
    }
}

/// Single-choice chips that wrap onto as many lines as they need.
private struct FlowChips: View {
    let items: [String]
    @Binding var chosen: String?

    var body: some View {
        WrapLayout(spacing: Space.s2) {
            ForEach(items, id: \.self) { item in
                let on = chosen == item
                Button {
                    chosen = on ? nil : item
                } label: {
                    Text(verbatim: item)
                        .font(.topsetCallout.weight(on ? .semibold : .medium))
                        .foregroundStyle(on ? Palette.bg : Palette.ink)
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: 38)
                        .background(on ? Palette.ink : Palette.fillControl, in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: chosen)
    }
}

/// Lays subviews left to right and wraps to a new line when one won't fit.
private struct WrapLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(subviews, width: proposal.width ?? .infinity)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed =
                rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
            rows[rows.count - 1] = row
        }
        return rows
    }
}
