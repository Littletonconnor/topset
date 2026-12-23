import DesignSystem
import SwiftUI
import Training

/// Onboarding's two required questions: what they train for and how long
/// they have lifted. Together they set starting rep ranges and how fast
/// weights go up. The name is optional.
struct AboutYouScreen: View {
    let onContinue: (AboutYouForm) -> Void
    @State private var form: AboutYouForm

    init(name: String, onContinue: @escaping (AboutYouForm) -> Void) {
        self.onContinue = onContinue
        _form = State(initialValue: AboutYouForm(name: name))
    }

    var body: some View {
        Form {
            SetupTitle(
                title: Text("About you"),
                subtitle: Text("These set your starting rep ranges and weights.")
            )
            Section {
                TextField("Name", text: $form.name)
                    .textContentType(.name)
                    .submitLabel(.done)
            } header: {
                SectionLabel("Name")
            } footer: {
                Text("Optional. Your AI uses it in check-ins.")
            }
            Section(label: "What are you training for?") {
                ForEach(Goal.allCases, id: \.self) { goal in
                    SceneChoice(
                        goal.title, detail: goal.detail, exerciseID: goal.liftID, isSelected: form.goal == goal
                    ) { form.goal = goal }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Space.s3, trailing: 0))
            }
            Section {
                Picker("How long have you been lifting?", selection: $form.experience) {
                    ForEach(Experience.allCases, id: \.self) { level in
                        Text(level.title).tag(Optional(level))
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                SectionLabel("How long have you been lifting?")
            } footer: {
                Text("Sets your starting rep ranges and how fast weights go up.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Continue") { onContinue(form) }
                .disabled(!form.canContinue)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .cue(.selection, trigger: form.goal)
        .cue(.selection, trigger: form.experience)
    }
}

#Preview {
    NavigationStack {
        AboutYouScreen(name: "Connor") { _ in }
    }
}
