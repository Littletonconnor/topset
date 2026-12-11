import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Step 2 of building: the week's days, each opened to choose its
/// exercises, and the sets each muscle gets in a week.
struct WeekPlanScreen: View {
    @Bindable var draft: PlanDraft
    let onDay: (String) -> Void
    let onNext: () -> Void

    var body: some View {
        List {
            Section {
                ForEach(draft.plan.days) { day in
                    Button { onDay(day.dayKey) } label: { DayRow(day: day) }
                        .listRowBackground(Palette.surface1)
                }
            } header: {
                StepHeader(step: 2, title: "Your week")
            } footer: {
                Text(verbatim: "\(dayCount). Tap one to choose its exercises.")
            }
            if !volume.isEmpty {
                Section {
                    VolumeBars(rows: volume)
                        .listRowBackground(Palette.surface1)
                } header: {
                    Text("Sets per muscle, per week")
                } footer: {
                    Text("The grey band is where most lifters grow: 10 to 20 hard sets a week.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: draft.plan.name))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Next: review", action: onNext)
                .disabled(!draft.isComplete)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var dayCount: String {
        let names = ["", "One day", "Two days", "Three days", "Four days", "Five days", "Six days", "Seven days"]
        return names[min(draft.plan.days.count, 7)]
    }

    private var volume: [PlanVolume.Row] {
        PlanVolume.weekly(draft.plan.days) { Catalog.exercise($0)?.input }
    }
}

/// A day: its weekday, name and size, or what it still needs.
struct DayRow: View {
    let day: ProgramDay

    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: day.weekday?.short.uppercased() ?? "ANY")
                .font(.topsetLabel)
                .tracking(0.96)
                .foregroundStyle(Palette.accentText)
                .frame(width: 36, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Palette.ink3)
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private var summary: String {
        day.prescriptions.isEmpty ? "No exercises yet" : PlanText.summary(day, defaultRest: { Catalog.defaultRest($0) })
    }
}
