import Contracts
import DesignSystem
import SwiftUI

/// One thin segment a week: done weeks in ink, this week in blue, weeks to
/// come in grey, deloads striped. For cards; WeekProgress is the one you tap.
struct WeekBar: View {
    let plan: ProgramSpec
    /// The calendar's week now, or nil before the program starts.
    let current: Int?

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...max(1, plan.weeks), id: \.self) { week in
                Capsule()
                    .fill(fill(week))
                    .overlay {
                        if PlanWeek.deload(in: plan, week: week) != nil { Stripes().clipShape(Capsule()) }
                    }
                    .frame(height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: label))
    }

    private func fill(_ week: Int) -> Color {
        guard let current else { return Palette.surface3 }
        if week == current { return Palette.accent }
        return week < current ? Palette.ink3 : Palette.surface3
    }

    private var label: String {
        guard let current else { return "\(plan.weeks) weeks, not started" }
        return "Week \(current) of \(plan.weeks)"
    }
}
