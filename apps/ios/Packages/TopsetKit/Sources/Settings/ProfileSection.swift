import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Name, goal and experience: the answers from onboarding, editable here.
/// Goal and experience shape the starting plan for exercises added later.
struct ProfileSection: View {
    @Bindable var athlete: Athlete
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            TextField("Name", text: $athlete.displayName)
                .textContentType(.name)
                .onSubmit(save)
            Picker("Goal", selection: $athlete.goal) {
                ForEach(Goal.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Picker("Lifting for", selection: $athlete.experience) {
                ForEach(Experience.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            if let email = athlete.email {
                LabeledContent("Email", value: email)
            }
        } header: {
            Text("Profile")
        } footer: {
            Text("Sets the starting rep ranges for exercises you add, and how fast weights go up.")
        }
        .onChange(of: athlete.goal) { save() }
        .onChange(of: athlete.experience) { save() }
    }

    private func save() {
        athlete.displayName = String(athlete.displayName.trimmingCharacters(in: .whitespaces).prefix(40))
        Profile(context: context).save()
    }
}
