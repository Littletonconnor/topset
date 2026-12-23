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
                ForEach(Array(draft.plan.days.enumerated()), id: \.element.id) { index, day in
                    Button {
                        onDay(day.dayKey)
                    } label: {
                        DayRow(day: day, chevron: true, place: index + 1)
                    }
                    .listRowBackground(Palette.surface1)
                }
            } header: {
                StepHeader(step: 2, title: "Your week", lift: draft.plan.leadLift ?? draft.goal.liftID)
            } footer: {
                Text(verbatim: "\(dayCount). Tap one to choose its exercises.")
            }
            let volume = PlanVolume.everyGroup(draft.volume)
            if !volume.isEmpty {
                Section {
                    VolumeRangeBars(
                        volume.map {
                            VolumeRangeBars.Row(
                                PlanReview.name($0.group), before: $0.sets, after: $0.sets,
                                range: PlanVolume.range(for: $0.group))
                        },
                        framed: false
                    )
                    .listRowBackground(Palette.surface1)
                } header: {
                    InfoHeader("Sets per muscle", topic: .weeklySets)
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
}

/// A day: its weekday, name and size, or what it still needs. Inside a
/// NavigationLink the system draws the chevron, so pass `chevron: true` only
/// for a plain button that opens the day.
struct DayRow: View {
    let day: ProgramDay
    var chevron = false
    /// The day's place in a program on any days: "1", "2", in place of a weekday.
    var place: Int?
    @ScaledMetric(relativeTo: .subheadline) private var dayWidth: CGFloat = 36
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: Space.s3))
        layout {
            Text(verbatim: day.weekday?.short ?? place.map { "\($0)" } ?? "Any")
                .font(.topsetLabel)
                .foregroundStyle(Palette.ink2)
                .lineLimit(1)
                .frame(minWidth: dayWidth, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            if chevron { Chevron() }
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private var summary: String {
        day.prescriptions.isEmpty ? "No exercises yet" : PlanText.summary(day, defaultRest: { Catalog.defaultRest($0) })
    }
}
