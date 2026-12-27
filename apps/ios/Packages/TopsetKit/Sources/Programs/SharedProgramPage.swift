import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// A friend's program before the lifter starts it: the friend's pin beside an empty one, the week to read,
/// when it starts and one button.
struct SharedProgramPage: View {
    let shared: SharedProgramRecord
    let draft: PlanDraft
    let onDay: (String) -> Void
    let onStart: (Date) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Query private var states: [FriendsState]
    @State private var startOn: Date
    @State private var confirming = false

    init(
        shared: SharedProgramRecord, draft: PlanDraft, onDay: @escaping (String) -> Void,
        onStart: @escaping (Date) -> Void
    ) {
        self.shared = shared
        self.draft = draft
        self.onDay = onDay
        self.onStart = onStart
        _startOn = State(initialValue: ProgramCalendar.defaultStart(for: draft.plan.days))
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Space.s3) {
                    if !shared.full {
                        WeekPins(Self.pins(shared), light: TrailLight(at: .now))
                            .frame(height: 300)
                            .clipShape(.rect(cornerRadius: Radius.xl))
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: Self.title(shared)).font(.topsetTitle2).foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: Self.detail(shared)).font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.s1)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            if !draft.plan.percentLifts.isEmpty { maxesSection }
            weekSection
            Section {
                StartDateRow(date: $startOn, note: StartDateRow.note(for: startOn, days: draft.plan.days))
                    .listRowBackground(Palette.surface1)
            } footer: {
                if let sharing { Text(verbatim: sharing) }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .titleOnScroll(shared.plan.name, after: 320)
        .scrollEdgeEffectStyle(.hard, for: .bottom)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(startTitle, detail: nil) {
                if current == nil { onStart(startOn) } else { confirming = true }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .alert(Text(verbatim: "Start \(shared.plan.name)?"), isPresented: $confirming, presenting: current) { _ in
            Button("Start") { onStart(startOn) }
            Button("Cancel", role: .cancel) {}
        } message: { running in
            Text(verbatim: StartDateRow.replaced(running, by: startOn))
        }
    }

    private var maxesSection: some View {
        Section {
            ForEach(draft.plan.percentLifts, id: \.self) { lift in
                MaxRow(plan: draft.plan, exerciseID: lift, week: 1) {
                    draft.plan = draft.plan.settingMax($0, of: lift)
                }
                .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel("Your maxes")
        } footer: {
            Text("The most you could lift once on a normal day. Tap one to change it.")
        }
    }

    private var weekSection: some View {
        Section {
            ForEach(Array(draft.plan.days.enumerated()), id: \.element.dayKey) { index, day in
                Button {
                    onDay(day.dayKey)
                } label: {
                    DayRow(day: day, chevron: true, place: index + 1).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel("Your week")
        }
    }

    private var current: Program? { programs.first { $0.status == .active } }

    private var startTitle: String {
        shared.full ? String(localized: "Start it") : String(localized: "Start with \(shared.firstName)")
    }

    /// What starting shows the friend; nil once they are friends, and when starting alone.
    private var sharing: String? {
        guard !shared.full, states.first?.tab.people.contains(where: { $0.athleteID == shared.athleteID }) != true
        else { return nil }
        return Self.sharing(shared, weights: FriendsState.nextFriendSeesWeights(states.first))
    }
}

extension SharedProgramPage {
    /// "Train Strength and Size with Connor".
    static func title(_ shared: SharedProgramRecord) -> String {
        shared.full
            ? shared.plan.name : String(localized: "Train \(shared.plan.name) with \(shared.firstName)")
    }

    /// "4 days a week, 8 weeks. You start at week 1, and Topset finds your weights."
    static func detail(_ shared: SharedProgramRecord) -> String {
        let length = String(localized: "\(shared.plan.days.count) days a week, \(shared.plan.weeks) weeks.")
        let start =
            shared.full
            ? String(localized: "Four people already run it with \(shared.firstName), so this copy is just for you.")
            : String(localized: "You start at week 1, and Topset finds your weights.")
        return "\(length) \(start)"
    }

    static func sharing(_ shared: SharedProgramRecord, weights: Bool) -> String {
        weights
            ? String(
                localized:
                    "Starting makes you friends: \(shared.firstName) sees your workouts and weights. Change that any time in What friends see."
            )
            : String(
                localized:
                    "Starting makes you friends: \(shared.firstName) sees your workouts, with your lifts left out. Change that any time in What friends see."
            )
    }

    /// The friend's week as a full pin, and the lifter's place beside it.
    static func pins(_ shared: SharedProgramRecord) -> [WeekPin] {
        let days = shared.plan.days
        return [
            WeekPin(
                id: shared.athleteID, owner: .friend, name: shared.firstName, color: PlateColor(place: 1),
                places: days.map { WeekPin.Place(id: $0.dayKey, name: $0.name, isDone: true) }),
            WeekPin(
                id: "me", owner: .open, name: String(localized: "You"), color: .blue,
                places: days.map { WeekPin.Place(id: $0.dayKey, name: $0.name, isDone: false) }),
        ]
    }
}
