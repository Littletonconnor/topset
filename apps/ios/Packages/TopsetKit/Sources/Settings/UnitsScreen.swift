import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Units and equipment: pounds, and the gyms suggested weights snap to.
struct UnitsScreen: View {
    let athlete: Athlete

    @Environment(\.modelContext) private var context
    /// The athlete's gyms, oldest first, ordered by the database rather than on each render.
    @Query(sort: \Gym.createdAt) private var gyms: [Gym]
    @State private var naming = false
    @State private var newName = ""

    var body: some View {
        Form {
            Section {
                LabeledContent("Units", value: String(localized: "Pounds"))
            } footer: {
                Text(
                    "Every weight in the app, exports and AI data is in pounds. One unit keeps your history and your AI's numbers consistent."
                )
            }
            gymsSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Units and equipment")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Add a gym", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Add") {
                let name = newName.trimmingCharacters(in: .whitespaces)
                Profile(context: context).addGym(
                    named: name.isEmpty ? GymType.home.title : name, kind: .home, for: athlete)
            }
        } message: {
            Text("It starts with a home gym's usual equipment. Change it next.")
        }
    }

    private var gymsSection: some View {
        Section {
            ForEach(gyms) { gym in
                NavigationLink {
                    GymScreen(gym: gym, athlete: athlete)
                } label: {
                    LabeledContent {
                        if gym.isDefault { Text("Default") }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: gym.name)
                            Text(verbatim: GymScreen.summary(gym)).font(.topsetFootnote).foregroundStyle(
                                Palette.ink2)
                        }
                    }
                }
                .contextMenu {
                    if !gym.isDefault {
                        Button("Make default", systemImage: "star") {
                            Profile(context: context).makeDefault(gym, for: athlete)
                        }
                    }
                    if gyms.count > 1 {
                        Button("Remove", systemImage: "trash", role: .destructive) {
                            Profile(context: context).remove(gym, from: athlete)
                        }
                    }
                }
            }
            Button("Add a gym", systemImage: "plus") {
                newName = ""
                naming = true
            }
        } header: {
            SectionLabel("Gyms")
        } footer: {
            Text(
                "Suggested weights and plate math use the default gym. Press and hold a gym to make it the default or remove it."
            )
        }
    }
}
