import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// You › Apple Health: what Topset saves and reads, the button that opens
/// iOS's access sheet, and which AIs may see health data.
struct HealthScreen: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @Query private var metrics: [BodyMetric]

    init(permissions: SystemPermissions) {
        self.permissions = permissions
        let since = Date.now.addingTimeInterval(-14 * 86_400)
        _metrics = Query(
            filter: #Predicate<BodyMetric> { $0.measuredAt >= since }, sort: \BodyMetric.measuredAt, order: .reverse)
    }

    var body: some View {
        Form {
            // No header on the first group: under the inline title a small caps
            // header reads as a ghost behind the bar's blur once it scrolls.
            Section {
                SettingsLabel(
                    "Workouts", detail: "Strength training, time and calories",
                    symbol: "figure.strengthtraining.traditional")
            } footer: {
                Text("Topset saves each finished workout to Apple Health.")
            }
            readings
            access
            if !connections.isEmpty { sharedSection }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Apple Health")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var readings: some View {
        Section {
            reading("Bodyweight", .bodyweightLb, symbol: "scalemass")
            reading("Resting heart rate", .restingHrBpm, symbol: "heart")
            reading("Heart rate variability", .hrvMs, symbol: "waveform.path.ecg")
            reading("Sleep", .sleepMin, symbol: "bed.double")
        } header: {
            SectionLabel("Topset reads")
        } footer: {
            Text("Readiness starts after 14 days of data.")
        }
    }

    private var access: some View {
        Section {
            Button("Choose what Topset can use") {
                Task { await permissions.requestHealth() }
            }
            .fontWeight(.semibold)
            .foregroundStyle(Palette.accentText)
            Button("Open the Health app") {
                if let url = URL(string: "x-apple-health://") { openURL(url) }
            }
            .fontWeight(.semibold)
            .foregroundStyle(Palette.accentText)
        } footer: {
            Text("iOS asks once. After that, change access in the Health app › Profile › Apps › Topset.")
        }
    }

    /// One switch per connected AI, with its tile.
    private var sharedSection: some View {
        Section {
            ForEach(connections) { connection in
                Toggle(isOn: shares(connection)) {
                    HStack(spacing: Space.s3) {
                        AIMark(client: connection.client.rawValue, size: 30)
                        Text(verbatim: connection.displayName)
                    }
                }
            }
        } header: {
            SectionLabel("Shared with your AI")
        } footer: {
            Text("Health data reaches an AI only if you turn it on here.")
        }
    }

    private func reading(_ title: LocalizedStringKey, _ kind: MetricKind, symbol: String) -> some View {
        let latest = metrics.first { $0.kind == kind }
        return LabeledContent {
            Text(verbatim: latest.map { Self.text(kind, value: $0.value) } ?? "–")
                .monospacedDigit()
        } label: {
            SettingsLabel(title, symbol: symbol)
        }
    }

    /// "182 lb", "54 bpm", "61 ms", "7 h 20 m".
    static func text(_ kind: MetricKind, value: Double) -> String {
        switch kind {
        case .bodyweightLb: "\(poundsText(value)) lb"
        case .restingHrBpm: "\(Int(value.rounded())) bpm"
        case .hrvMs: "\(Int(value.rounded())) ms"
        case .sleepMin:
            "\(Int(value.rounded()) / 60) h \(Int(value.rounded()) % 60) m"
        }
    }

    private func shares(_ connection: AIConnection) -> Binding<Bool> {
        Binding(
            get: { connection.sharesHealth },
            set: {
                connection.sharesHealth = $0
                Profile(context: context).save()
            }
        )
    }
}
