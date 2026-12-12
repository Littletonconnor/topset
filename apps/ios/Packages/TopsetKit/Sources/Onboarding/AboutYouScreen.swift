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
                subtitle: Text("Two quick answers so your AI and your starting weights make sense.")
            )
            Section {
                TextField("Name", text: $form.name)
                    .textContentType(.name)
                    .submitLabel(.done)
            } header: {
                SectionLabel("Name")
            } footer: {
                Text("Optional. Your AI uses it in reports.")
            }
            Section(label: "What are you training for?") {
                ForEach(Goal.allCases, id: \.self) { goal in
                    goalRow(goal)
                }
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
        .sensoryFeedback(.selection, trigger: form.goal)
        .sensoryFeedback(.selection, trigger: form.experience)
    }

    private func goalRow(_ goal: Goal) -> some View {
        Button {
            form.goal = goal
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(goal.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer()
                if form.goal == goal {
                    Image(systemName: "checkmark")
                        .fontWeight(.bold)
                        .foregroundStyle(Palette.accentText)
                }
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(form.goal == goal ? .isSelected : [])
    }
}

#Preview {
    NavigationStack {
        AboutYouScreen(name: "Connor") { _ in }
    }
}
