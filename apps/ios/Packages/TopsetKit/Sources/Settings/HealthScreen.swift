import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Apple Health: what Topset saves and reads, the button that opens
/// iOS's access sheet, and which AIs may see health data.
struct HealthScreen: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]

    var body: some View {
        Form {
            Section(label: "Topset saves") {
                LabeledContent("Workouts", value: String(localized: "Strength training, time and calories"))
            }
            Section {
                LabeledContent("Bodyweight", value: String(localized: "For bodyweight sets"))
                LabeledContent("Resting heart rate", value: String(localized: "Readiness"))
                LabeledContent("Heart rate variability", value: String(localized: "Readiness"))
                LabeledContent("Sleep", value: String(localized: "Readiness"))
            } header: {
                SectionLabel("Topset reads")
            } footer: {
                Text("Readiness starts after 14 days of data.")
            }
            Section {
                Button("Choose what Topset can use") {
                    Task { await permissions.requestHealth() }
                }
                Button("Open the Health app") {
                    if let url = URL(string: "x-apple-health://") { openURL(url) }
                }
            } footer: {
                Text("iOS asks once. After that, change access in the Health app › Profile › Apps › Topset.")
            }
            if !connections.isEmpty {
                Section {
                    ForEach(connections) { connection in
                        Toggle(connection.displayName, isOn: shares(connection))
                    }
                } header: {
                    SectionLabel("Shared with your AI")
                } footer: {
                    Text("Health data reaches an AI only if you turn it on here.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Apple Health")
        .navigationBarTitleDisplayMode(.inline)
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
