import Contracts
import DesignSystem
import Foundation
import SwiftUI

/// The program's weeks as a row of small buttons: done, now, deload, or
/// still to come. One of the four custom controls; it has no system twin.
struct WeekChips: View {
    let weeks: Int
    let current: Int?
    let deload: PlanDeload?
    @Binding var selected: Int

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s1) {
                ForEach(1...max(1, weeks), id: \.self) { week in
                    chip(week)
                }
            }
            .padding(.horizontal, Space.s4)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func chip(_ week: Int) -> some View {
        let isSelected = week == selected
        return Button {
            selected = week
        } label: {
            VStack(spacing: 2) {
                Text(verbatim: "\(week)").font(.topsetHeadline).monospacedDigit()
                Text(verbatim: label(week)).font(.topsetMicro).tracking(0.5).lineLimit(1).fixedSize()
            }
            .padding(.horizontal, Space.s2)
            .foregroundStyle(isSelected ? Palette.onAccent : (week == current ? Palette.accentText : Palette.ink))
            .frame(minWidth: 48, minHeight: 52)
            .background(isSelected ? Palette.accent : Palette.surface1, in: .rect(cornerRadius: Radius.sm))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "Week \(week), \(label(week).lowercased())"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func label(_ week: Int) -> String {
        if deload?.weeks.contains(week) == true { return "DELOAD" }
        guard let current else { return "WK" }
        if week < current { return "DONE" }
        return week == current ? "NOW" : "WK"
    }
}
