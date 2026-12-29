import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Body: the weight on the lifter's own scale first, then its chart, their goal and each measurement. The big
/// number is the 7-day average, so one heavy morning doesn't swing it, and its change says the direction only: cutting
/// and bulking are both progress. Everything here is the lifter's own and works without an AI.
struct BodyScreen: View {
    let permissions: SystemPermissions

    @Query(BodyQuery.entries()) private var rows: [BodyMetric]
    @State private var logging: MetricKind?
    @State private var goal: WeightGoal?
    @State private var held: [HeldLift] = []
    @State private var isPicking = false
    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime

    var body: some View {
        let weight = BodyQuery.days(.bodyweightLb, in: rows)
        let light = TrailLight(at: skyTime ?? .now)
        let read = weight.isEmpty ? nil : goal.map { WeightTrailRead($0, days: weight) }
        SkyPage(title: String(localized: "Body"), light: light, spacing: Space.s5) { place in
            BodyHeader(sky: sky(weight, read: read), place: place, light: light)
        } rest: {
            if weight.isEmpty {
                firstWeighIn
            } else {
                PageRows {
                    if weight.count > 1 {
                        BodyChart(kind: .bodyweightLb, days: weight).padding(.vertical, Space.s2)
                    }
                    weightRows(read)
                }
                if let read { WeightGoalLifts(goal: read.goal, held: held) }
            }
            measurements
        }
        .safeAreaBar(edge: .bottom) {
            if weight.isEmpty {
                PrimaryButton("Log weight") { logging = .bodyweightLb }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Log body", systemImage: "plus") { logging = .bodyweightLb }
            }
        }
        .sheet(item: $logging) { kind in
            LogBodySheet(primary: kind, permissions: permissions)
        }
        .sheet(isPresented: $isPicking, onDismiss: { goal = WeightGoal.read() }) {
            WeightFlow { isPicking = false }
        }
        .onAppear { goal = WeightGoal.read() }
        .task(id: goal) {
            held = []
            guard let goal, goal.direction == .lose,
                let plan = ProgramBook(context: context).activeProgram()?.current?.plan
            else { return }
            held = await HeldLift.read(goal, in: plan, container: context.container)
        }
    }

    private func sky(_ weight: [BodyQuery.Day], read: WeightTrailRead?) -> BodySky {
        guard let trend = BodyQuery.trend(weight), let newest = weight.first else { return .first }
        return .weight(trend, last: newest.measuredAt, goal: read)
    }

    /// Their goal, then every weigh-in, so even a first one can be opened and changed.
    @ViewBuilder
    private func weightRows(_ read: WeightTrailRead?) -> some View {
        Button {
            isPicking = true
        } label: {
            if let read {
                PageLink(read.goal.isDone() ? "Pick what’s next" : "Change your goal")
            } else {
                PageLink("Gain, hold or lose", detail: "Pick one, and see if you’re on pace")
            }
        }
        NavigationLink(value: SettingsPage.measurement(MetricKind.bodyweightLb.rawValue)) {
            PageLink("Every weigh-in")
        }
    }

    /// Nothing logged yet: Apple Health, so a smart scale fills it in without typing.
    private var firstWeighIn: some View {
        PageRows {
            Button {
                Task { await permissions.requestHealth() }
            } label: {
                PageLink("Read weight from Apple Health", detail: "Weigh-ins from your scale show here")
            }
        }
    }

    /// Each logged measure, then one blue row to add another, from a menu.
    private var measurements: some View {
        let logged = BodyQuery.logged(in: rows).filter { $0 != .bodyweightLb }
        return TitledSection("Measurements") {
            PageRows {
                ForEach(logged, id: \.self) { kind in
                    measurementRow(kind)
                }
                Menu {
                    ForEach(MetricKind.body.filter { $0 != .bodyweightLb && !logged.contains($0) }, id: \.self) {
                        kind in
                        Button(BodyText.title(kind)) { logging = kind }
                    }
                } label: {
                    Label("Add a measurement", systemImage: "plus")
                        .foregroundStyle(Palette.accentText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
            }
        }
    }

    private func measurementRow(_ kind: MetricKind) -> some View {
        let days = BodyQuery.days(kind, in: rows)
        let trend = BodyQuery.trend(days)
        return NavigationLink(value: SettingsPage.measurement(kind.rawValue)) {
            PageLink {
                LabeledContent {
                    Text(verbatim: days.first.map { BodyText.text(kind, $0.value) } ?? "")
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: BodyText.title(kind))
                        Text(verbatim: Self.detail(kind, days: days, trend: trend))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                }
            }
        }
        .contextMenu {
            Button("Log \(BodyText.title(kind).lowercased())", systemImage: "plus") { logging = kind }
        }
    }

    /// "Down 0.5 in over 4 weeks" once there are 4 weeks, else the latest date ("Dec 6"),
    /// and Apple Health's name on a reading that came from it.
    static func detail(_ kind: MetricKind, days: [BodyQuery.Day], trend: BodyTrend?) -> String {
        if let change = trend?.change4w { return BodyText.change(kind, change) }
        guard let latest = days.first else { return "" }
        let date = latest.measuredAt.formatted(.dateTime.month(.abbreviated).day())
        return latest.isManual ? date : "Apple Health · \(date)"
    }
}
