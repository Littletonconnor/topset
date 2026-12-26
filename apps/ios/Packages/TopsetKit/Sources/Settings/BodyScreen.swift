import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Body: the weight trend first, then each measurement, then progress
/// photos. The big number is the 7-day average, so one heavy morning doesn't
/// swing it, and its change says the direction only: cutting and bulking are
/// both progress. Everything here is the lifter's own and works without an AI.
struct BodyScreen: View {
    let permissions: SystemPermissions

    @Query(BodyQuery.entries()) private var rows: [BodyMetric]
    @State private var logging: MetricKind?
    @State private var goal: WeightGoal?
    @State private var held: [HeldLift] = []
    @State private var isPicking = false
    @Environment(\.modelContext) private var context

    var body: some View {
        let weight = BodyQuery.days(.bodyweightLb, in: rows)
        Form {
            // The scale is the picture once there is a goal.
            if goal == nil || weight.isEmpty {
                SceneSection(
                    SceneCard(
                        "bodyweight-squat",
                        title: weight.isEmpty
                            ? Text("Weigh in, then watch the trend") : Text("Watch the trend, not the day"),
                        detail: weight.isEmpty ? nil : Text("Weighed on ^[\(weight.count) day](inflect: true)")))
            }
            if weight.isEmpty {
                firstWeighIn
            } else if let goal, let trend = BodyQuery.trend(weight), let newest = weight.first {
                WeightGoalSections(
                    read: WeightTrailRead(goal, days: weight), trend: trend, lastLogged: newest.measuredAt,
                    held: held
                ) { isPicking = true }
            } else {
                weightSections(weight)
            }
            measurements
            photos
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Body")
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

    /// One card: the 7-day average, its chart once there are two days, then
    /// every weigh-in, so even a first one can be opened and changed.
    @ViewBuilder
    private func weightSections(_ days: [BodyQuery.Day]) -> some View {
        Section(label: "Weight") {
            if let trend = BodyQuery.trend(days), let newest = days.first {
                VStack(alignment: .leading, spacing: Space.s4) {
                    BodyHero(kind: .bodyweightLb, trend: trend, lastLogged: newest.measuredAt)
                    if days.count > 1 { BodyChart(kind: .bodyweightLb, days: days) }
                }
                .padding(.vertical, Space.s2)
            }
            Button {
                isPicking = true
            } label: {
                SettingsLabel(
                    "Gain, hold or lose", detail: "Pick one, and see if you’re on pace", symbol: "flag")
            }
            NavigationLink(value: SettingsPage.measurement(MetricKind.bodyweightLb.rawValue)) {
                Text("Every weigh-in")
            }
        }
    }

    /// Nothing logged yet: one clear first step, and Apple Health so a smart
    /// scale fills it in without typing. The chart takes no space.
    @ViewBuilder
    private var firstWeighIn: some View {
        Section {
            EmptyCard(
                systemImage: "scalemass", title: "Log your first weigh-in",
                message:
                    "Weigh in a few mornings a week. Topset charts the weekly average, so one high day doesn't move your trend."
            ) {
                CardButton("Log weight") { logging = .bodyweightLb }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
        Section(label: "Apple Health") {
            Button {
                Task { await permissions.requestHealth() }
            } label: {
                SettingsLabel(
                    "Read weight from Apple Health", detail: "Weigh-ins from your scale show here", symbol: "heart")
            }
        }
    }

    /// Each logged measure, then one blue row to add another, from a menu.
    private var measurements: some View {
        let logged = BodyQuery.logged(in: rows).filter { $0 != .bodyweightLb }
        return Section(label: "Measurements") {
            ForEach(logged, id: \.self) { kind in
                measurementRow(kind)
            }
            Menu {
                ForEach(MetricKind.body.filter { $0 != .bodyweightLb && !logged.contains($0) }, id: \.self) { kind in
                    Button(BodyText.title(kind)) { logging = kind }
                }
            } label: {
                Label("Add a measurement", systemImage: "plus")
                    .foregroundStyle(.tint)
            }
        } footer: {
            if logged.isEmpty { Text("Waist, chest, arms, thighs and more.") }
        }
    }

    private func measurementRow(_ kind: MetricKind) -> some View {
        let days = BodyQuery.days(kind, in: rows)
        let trend = BodyQuery.trend(days)
        return NavigationLink(value: SettingsPage.measurement(kind.rawValue)) {
            LabeledContent {
                Text(verbatim: days.first.map { BodyText.text(kind, $0.value) } ?? "")
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: BodyText.title(kind)).foregroundStyle(Palette.ink)
                    Text(verbatim: Self.detail(kind, days: days, trend: trend))
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
        .contextMenu {
            Button("Log \(BodyText.title(kind).lowercased())", systemImage: "plus") { logging = kind }
        }
    }

    private var photos: some View {
        Section {
            NavigationLink(value: SettingsPage.photos) {
                SettingsLabel("Progress photos", detail: "Only on this iPhone", symbol: "photo.on.rectangle")
            }
        }
    }

    /// "Down 0.5 in in 4 weeks" once there are 4 weeks, else the latest date ("Dec 6"),
    /// and Apple Health's name on a reading that came from it.
    static func detail(_ kind: MetricKind, days: [BodyQuery.Day], trend: BodyTrend?) -> String {
        if let change = trend?.change4w { return BodyText.change(kind, change) }
        guard let latest = days.first else { return "" }
        let date = latest.measuredAt.formatted(.dateTime.month(.abbreviated).day())
        return latest.isManual ? date : "Apple Health · \(date)"
    }
}
