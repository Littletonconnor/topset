import DesignSystem
import SwiftUI

/// Asks once before an undo: what comes off, and that it is saved as a new
/// version so it can be redone.
struct UndoSheet: View {
    let title: String
    let steps: [(String, String)]
    let confirm: LocalizedStringKey
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            Text(verbatim: title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    if index > 0 { Divider().overlay(Palette.separator) }
                    HStack(alignment: .top, spacing: Space.s3) {
                        Text(verbatim: "\(index + 1)")
                            .font(.system(.footnote, design: .rounded, weight: .bold))
                            .foregroundStyle(Palette.ink2)
                            .frame(width: 26, height: 26)
                            .background(Palette.fillControl, in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: step.0).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                            Text(verbatim: step.1).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(Space.s4)
                }
            }
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
            VStack(spacing: Space.s1) {
                PrimaryButton(confirm, action: onConfirm)
                Button("Cancel") { dismiss() }
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s6)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
