import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// About you, from Get set up on Today: what the lifter trains for and how
/// long they have lifted, both in view above Save. Together they set starting
/// rep ranges and how fast weights go up. The optional name comes last.
public struct AboutYouSheet: View {
    private let athlete: Athlete

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var form: AboutYouForm

    public init(athlete: Athlete) {
        self.athlete = athlete
        _form = State(initialValue: AboutYouForm(athlete))
    }

    public var body: some View {
        NavigationStack {
            page
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
    }

    private var page: some View {
        Form {
            SetupTitle(
                title: Text("About you"),
                subtitle: Text("These set your starting rep ranges and weights.")
            )
            Section(label: "What are you training for?") {
                ForEach(Goal.allCases, id: \.self) { goal in
                    SceneChoice(
                        goal.title, detail: goal.detail, exerciseID: goal.liftID, isSelected: form.goal == goal,
                        isShort: true
                    ) { form.goal = goal }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Space.s2, trailing: 0))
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
                Text("Sets how fast your weights go up.")
            }
            Section {
                TextField("Name", text: $form.name)
                    .textContentType(.name)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
            } header: {
                SectionLabel("Name (optional)")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Save") {
                form.save(to: athlete, in: Profile(context: context))
                dismiss()
            }
            .disabled(!form.canSave)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .cue(.selection, trigger: form.goal)
        .cue(.selection, trigger: form.experience)
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        AboutYouSheet(athlete: Athlete(displayName: "Sam", email: nil, appleUserID: nil, signIn: .device))
    }
    .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
