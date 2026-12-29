import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// When a ready-made program runs: on set days or any days, which ones or how many, and the date it starts.
/// The week under it follows each tap.
struct ReadyWhenSection: View {
    let plan: ProgramSpec
    /// False for a program that belongs on certain days: only its start date is asked.
    let picksDays: Bool
    /// The weekdays shown as picked, which can be more or fewer than the plan has.
    let weekdays: [Weekday]
    /// How many days a week the program can run.
    let dayCounts: [Int]
    /// How many days to pick, while the ones picked don't fit the program.
    let note: String?
    /// The days picked aren't the plan's yet, so it can't start.
    let isUnsettled: Bool
    let startOn: Date
    let onSchedule: (PlanSchedule) -> Void
    let onWeekdays: ([Weekday]) -> Void
    let onCount: (Int) -> Void
    let onStart: (Date) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s4) {
                if picksDays {
                    SchedulePicker(schedule: plan.schedule, onChange: onSchedule)
                    if plan.schedule == .setDays { strip } else if dayCounts.count > 1 { count }
                }
                StartDateRow(date: Binding(get: { startOn }, set: { onStart($0) }))
            }
            .padding(Space.s4)
            .cardSurface()
            if let words {
                Text(verbatim: words).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
        }
    }

    private var words: String? {
        note
            ?? (plan.schedule == .anyDays
                ? String(localized: "Do them in order, on whichever days you train.") : nil)
    }

    private var strip: some View {
        ToggleStrip(
            items: Weekday.allCases, selected: weekdays, minimum: 1,
            letter: { String($0.short.prefix(1)) }, name: { $0.name }, onChange: onWeekdays
        )
        .inFixedShape()
    }

    private var count: some View {
        HStack {
            Text("Days a week").font(.topsetBody).foregroundStyle(Palette.ink)
            Spacer(minLength: Space.s3)
            Picker("Days a week", selection: Binding(get: { plan.days.count }, set: { onCount($0) })) {
                ForEach(dayCounts, id: \.self) { Text(verbatim: "\($0)").tag($0) }
            }
            .pickerStyle(.menu)
            .labelsHidden()
        }
    }
}
