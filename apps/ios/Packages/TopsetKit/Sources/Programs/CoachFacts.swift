import DesignSystem
import Store
import SwiftUI

/// A checked row for each thing the week's answer looked at and found fine.
struct CoachFacts: View {
    private let facts: [CoachText.Fact]

    init(_ facts: [CoachText.Fact]) {
        self.facts = facts
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(facts) { fact in
                if fact.id != facts.first?.id { Divider().padding(.leading, PageRow.inset) }
                HStack(spacing: Space.s3) {
                    RowIcon("checkmark.circle.fill", tint: Palette.statusUp)
                    AnswerText(title: fact.title, detail: fact.detail)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }
}
