import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Step 2 of building: the week's days, each opened to choose its
/// exercises, and the sets each muscle gets in a week.
struct WeekPlanScreen: View {
    @Bindable var draft: PlanDraft
    let onDay: (String) -> Void
    let onNext: () -> Void

    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]

    var body: some View {
        List {
            if draft.hasEmptyDays {
                Section {
                    fillRow
                        .listRowBackground(Palette.surface1)
                } header: {
                    header
                }
            }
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
                if !draft.hasEmptyDays { header }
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

    private var fillRow: some View {
        Button(action: fill) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Fill these days for me").foregroundStyle(Palette.ink)
                    Text("Lifts, sets and reps for your goal and gym. Change any of them.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                RowIcon("wand.and.stars")
            }
        }
    }

    private var header: some View {
        StepHeader(step: 2, title: "Your week", lift: draft.plan.leadLift ?? draft.goal.liftID)
    }

    /// The ready-made week for the lifter's goal, fitted off the main actor.
    private func fill() {
        let input = draft.fillInput(athletes.first)
        let want = draft.fillWant
        Task {
            guard let ready = await ReadyProgram.find(want, for: input) else { return }
            Motion.animate(.layout) { draft.fillEmptyDays(from: ready.plan) }
            Diagnostics.note("empty days filled", area: "programs", ["days": .int(draft.plan.days.count)])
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
