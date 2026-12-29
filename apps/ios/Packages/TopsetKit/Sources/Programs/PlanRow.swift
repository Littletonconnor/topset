import DesignSystem
import SwiftUI

/// A fact about a program not started yet: what it is, a line on what that means, and its value on the right.
struct PlanRow: View {
    private let title: LocalizedStringKey
    private let value: String
    private let note: String?

    init(_ title: LocalizedStringKey, value: String, note: String? = nil) {
        self.title = title
        self.value = value
        self.note = note
    }

    var body: some View {
        SideBySide {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetBody).foregroundStyle(Palette.ink)
                if let note { Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            }
        } trailing: {
            Text(verbatim: value).font(.topsetBody).foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }
}
