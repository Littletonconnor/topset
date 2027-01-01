import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// You › Health and wearables: what the lifter wears, the latest of what Topset
/// really reads from Apple Health, what it saves there, and one way to change
/// access. Which AI sees health data is on each AI's own connection screen.
struct HealthScreen: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    /// Every live body entry, so weight shows Health's latest weigh-in however old.
    @Query(BodyQuery.entries()) private var bodyRows: [BodyMetric]
    /// Recovery readings of the last two weeks; older ones are no longer today's.
    @Query private var recovery: [BodyMetric]
    /// Until iOS has shown its sheet, the one access row asks; after, it opens Health.
    @State private var needsAsking = false
    /// What has sent cardio, and its last workout.
    @State private var sources: [String] = []
    @State private var last: LastIn?
    /// Today's steps so far; nil until some are read.
    @State private var steps: String?
    @State private var isConnecting = false

    init(permissions: SystemPermissions) {
        self.permissions = permissions
        _recovery = Query(
            BodyQuery.recent([.restingHrBpm, .hrvMs, .sleepMin], since: Date.now.addingTimeInterval(-14 * 86_400)))
    }

    var body: some View {
        let rows = Self.readings.compactMap { reading in
            latest(reading.kind).map { (reading: reading, value: $0.value) }
        }
        Form {
            SceneSection(
                SceneCard(
                    last?.exerciseID ?? "outdoor-run",
                    title: last.map { Text(verbatim: $0.title) }
                        ?? (needsAsking ? Text("Connect Apple Health") : Text("Wear it and it counts")),
                    detail: last.map { Text(verbatim: $0.detail) }
                        ?? Text("Workouts go in. Cardio, weight, sleep and heart rate come back.")))
            // Nothing below happens until iOS has asked, so the ask leads.
            if needsAsking { access }
            if !needsAsking || !sources.isEmpty { WearableSection(sources: sources) { isConnecting = true } }
            if !rows.isEmpty || steps != nil { readings(rows) }
            Section(label: "Saved to Health") {
                SettingsLabel(
                    "Workouts", detail: "Strength training and cardio, with time and distance",
                    symbol: "figure.strengthtraining.traditional")
                SettingsLabel("Body", detail: "Weight, waist and body fat you log", symbol: "figure")
            }
            if !needsAsking { access }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Health and wearables")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isConnecting) { ConnectWearableSheet() }
        .task { needsAsking = await permissions.healthNeedsAsking() }
        .task { await showWhatCameIn() }
    }

    /// Health's sheet, then what it let in, on this page while the lifter is still looking at it.
    private func allow() async {
        await permissions.requestHealth()
        needsAsking = await permissions.healthNeedsAsking()
        await showWhatCameIn()
    }

    /// What the phone holds now, then again once a read under way has finished.
    private func showWhatCameIn() async {
        await load()
        await permissions.healthRead()
        await load()
    }

    private func load() async {
        let cardio = await RunQuery.loadCardio(from: context.container).filter { $0.source != nil }
        sources = Set(cardio.compactMap(\.source)).union(RunSources.skipped()).sorted()
        last = cardio.first.map(LastIn.init)
        steps = await StepDaysFile().load()[LocalDate.string(for: .now)]?.formatted()
    }

    /// Only what Health really gave Topset: a measure with no reading takes no
    /// row, no readings take no section, and the lifter's own typed entries
    /// live on the Body page.
    private func readings(_ rows: [(reading: Reading, value: Double)]) -> some View {
        Section(label: "Read from Health") {
            ForEach(rows, id: \.reading.kind) { row in
                reading(row.reading.title, symbol: row.reading.symbol) {
                    Self.text(row.reading.kind, value: row.value)
                }
            }
            if let steps { reading("Steps today", symbol: "shoeprints.fill") { steps } }
        } footer: {
            Text(Self.readingsFooter)
        }
    }

    private func reading(_ title: LocalizedStringKey, symbol: String, value: () -> String) -> some View {
        LabeledContent {
            Text(verbatim: value())
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
        } label: {
            SettingsLabel(title, symbol: symbol)
        }
    }

    /// Where each reading comes from, so a lifter knows what fills the list.
    static let readingsFooter: LocalizedStringKey = """
        Weight, waist and body fat come from a smart scale or the Health app. \
        Heart rate, HRV and sleep come from Apple Watch or another tracker, and steps from your iPhone too.
        """

    /// One measure Topset reads from Health, in the page's order.
    struct Reading: Identifiable {
        let title: LocalizedStringKey
        let kind: MetricKind
        let symbol: String
        var id: MetricKind { kind }
    }

    static let readings = [
        Reading(title: "Weight", kind: .bodyweightLb, symbol: "scalemass"),
        Reading(title: "Waist", kind: .waistIn, symbol: "ruler"),
        Reading(title: "Body fat", kind: .bodyFatPct, symbol: "percent"),
        Reading(title: "Resting heart rate", kind: .restingHrBpm, symbol: "heart"),
        Reading(title: "Heart rate variability", kind: .hrvMs, symbol: "waveform.path.ecg"),
        Reading(title: "Sleep", kind: .sleepMin, symbol: "bed.double"),
    ]

    /// Measures read whatever their age; the rest only from the last two weeks.
    static let bodyKinds: Set<MetricKind> = [.bodyweightLb, .waistIn, .bodyFatPct]

    /// The newest reading of `kind` that came from Health, not typed into Topset.
    private func latest(_ kind: MetricKind) -> BodyMetric? {
        Self.latest(kind, in: Self.bodyKinds.contains(kind) ? bodyRows : recovery)
    }

    static func latest(_ kind: MetricKind, in rows: [BodyMetric]) -> BodyMetric? {
        rows.first { $0.kind == kind && !$0.isManual }
    }

    /// One row. Before iOS has asked, it shows Health's sheet; after, iOS
    /// offers no link to Topset's own page in Health, so it opens Health and
    /// says where to look.
    private var access: some View {
        Section {
            if needsAsking {
                Button("Allow Apple Health") {
                    Task { await allow() }
                }
                .fontWeight(.semibold)
                .foregroundStyle(Palette.accentText)
            } else {
                Button("Change access in Health") {
                    if let url = URL(string: "x-apple-health://") { openURL(url) }
                }
                .fontWeight(.semibold)
                .foregroundStyle(Palette.accentText)
            }
        } footer: {
            if needsAsking {
                Text("Choose what Topset saves and reads. You can change it any time.")
            } else {
                Text("In Health, tap your picture, then Apps › Topset.")
            }
        }
    }

    /// "182 lb", "54 bpm", "61 ms", "7 h 20 m", "33.5 in".
    static func text(_ kind: MetricKind, value: Double) -> String {
        switch kind {
        case .bodyweightLb: "\(loadLabel(value))"
        case .bodyFatPct, .waistIn, .chestIn, .hipsIn, .neckIn, .shouldersIn, .upperArmIn, .forearmIn, .thighIn,
            .calfIn:
            BodyText.text(kind, value)
        case .restingHrBpm: "\(Int(value.rounded())) bpm"
        case .hrvMs: "\(Int(value.rounded())) ms"
        case .sleepMin:
            "\(Int(value.rounded()) / 60) h \(Int(value.rounded()) % 60) m"
        }
    }
}
