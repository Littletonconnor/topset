import Contracts
import DesignSystem
import SwiftUI

/// Where you are in the block, first on the program's page: "Week 4 of 8"
/// with the week's dates, then one segment a week (done, now, to come,
/// deloads striped). Tapping a segment shows that week's days below; away
/// from this week, This week beside the dates brings it back. Before the program starts, the
/// start card shows the segments alone.
struct WeekProgress: View {
    let plan: ProgramSpec
    /// The calendar's week now.
    let current: Int?
    @Binding var selected: Int
    /// The selected week's dates, "Dec 7 – 13".
    var dates: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: "Week \(selected) of \(plan.weeks)").font(.topsetTitle2).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                if let dates {
                    Text(verbatim: dates).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                if selected != current, current != nil {
                    Button("This week") { selected = current ?? selected }
                        .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                }
            }
            WeekSegments(plan: plan, current: current, selected: $selected)
        }
        .padding(.horizontal, Space.s1)
    }
}

/// One segment a week: done, now, to come, deloads striped. Tapping one
/// selects that week.
struct WeekSegments: View {
    let plan: ProgramSpec
    /// The calendar's week now, or nil before the program starts.
    let current: Int?
    @Binding var selected: Int

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(1...max(1, plan.weeks), id: \.self) { week in
                segment(week)
            }
        }
        .cue(.selection, trigger: selected)
    }

    private func segment(_ week: Int) -> some View {
        Button {
            selected = week
        } label: {
            Capsule()
                .fill(fill(week))
                .overlay {
                    if PlanWeek.deload(in: plan, week: week) != nil { Stripes().clipShape(Capsule()) }
                }
                .overlay {
                    if week == selected, week != current { Capsule().strokeBorder(Palette.ink, lineWidth: 2) }
                }
                .frame(height: 10)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label(week)))
        .accessibilityAddTraits(week == selected ? .isSelected : [])
    }

    private func fill(_ week: Int) -> Color {
        guard let current else { return Palette.surface3 }
        if week == current { return Palette.accent }
        return week < current ? Palette.ink2 : Palette.surface3
    }

    private func label(_ week: Int) -> String {
        let deload = PlanWeek.deload(in: plan, week: week) != nil ? ", deload" : ""
        guard let current else { return "Week \(week)\(deload)" }
        let state = week < current ? ", done" : week == current ? ", this week" : ""
        return "Week \(week)\(state)\(deload)"
    }
}

/// Diagonal lines over a deload week's segment.
struct Stripes: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            var x: CGFloat = -size.height
            while x < size.width {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                x += 5
            }
            context.stroke(path, with: .color(Palette.ink3), lineWidth: 1.5)
        }
        .accessibilityHidden(true)
    }
}
