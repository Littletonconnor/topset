import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// You › Apple Health: what Topset saves to Health, the latest of what it
/// reads, and one way to change access. Which AI sees health data is on each
/// AI's own connection screen, so this page is about Health alone.
struct HealthScreen: View {
    let permissions: SystemPermissions

    @Environment(\.openURL) private var openURL
    /// Every live body entry, so weight shows the latest weigh-in however old.
    @Query(BodyQuery.entries()) private var bodyRows: [BodyMetric]
    /// Recovery readings of the last two weeks; older ones are no longer today's.
    @Query private var recovery: [BodyMetric]
    /// Until iOS has shown its sheet, the one access row asks; after, it opens Health.
    @State private var needsAsking = false

    init(permissions: SystemPermissions) {
        self.permissions = permissions
        let since = Date.now.addingTimeInterval(-14 * 86_400)
        let kinds = [MetricKind.restingHrBpm, .hrvMs, .sleepMin].map(\.rawValue)
        _recovery = Query(
            filter: #Predicate<BodyMetric> {
                $0.measuredAt >= since && $0.deletedAt == nil && kinds.contains($0.kindRaw)
            },
            sort: \BodyMetric.measuredAt, order: .reverse)
    }

    var body: some View {
        Form {
            Section(label: "Saved to Health") {
                SettingsLabel(
                    "Workouts", detail: "Strength training, time and calories",
                    symbol: "figure.strengthtraining.traditional")
                SettingsLabel("Body", detail: "Weight, waist and body fat you log", symbol: "figure")
            }
            readings
            access
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Apple Health")
        .navigationBarTitleDisplayMode(.inline)
        .task { needsAsking = await permissions.healthNeedsAsking() }
    }

    private var readings: some View {
        Section(label: "Read from Health") {
            reading("Weight", .bodyweightLb, in: bodyRows, symbol: "scalemass")
            reading("Waist", .waistIn, in: bodyRows, symbol: "scalemass")
            reading("Resting heart rate", .restingHrBpm, in: recovery, symbol: "heart")
            reading("Heart rate variability", .hrvMs, in: recovery, symbol: "waveform.path.ecg")
            reading("Sleep", .sleepMin, in: recovery, symbol: "bed.double")
        }
    }

    /// One row. Before iOS has asked, it shows Health's sheet; after, iOS
    /// offers no link to Topset's own page in Health, so it opens Health and
    /// says where to look.
    private var access: some View {
        Section {
            if needsAsking {
                Button("Allow Apple Health") {
                    Task {
                        await permissions.requestHealth()
                        needsAsking = await permissions.healthNeedsAsking()
                    }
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

    private func reading(
        _ title: LocalizedStringKey, _ kind: MetricKind, in rows: [BodyMetric], symbol: String
    ) -> some View {
        let latest = rows.first { $0.kind == kind }
        return LabeledContent {
            Text(verbatim: latest.map { Self.text(kind, value: $0.value) } ?? "–")
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(latest == nil ? Palette.ink2 : Palette.ink)
        } label: {
            SettingsLabel(title, symbol: symbol)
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
