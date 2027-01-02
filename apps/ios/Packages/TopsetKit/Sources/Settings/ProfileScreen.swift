import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Profile: who you are, what you train for, when you train and what to
/// work around. Goal and experience set starting rep ranges; every connected
/// AI reads the rest.
struct ProfileScreen: View {
    @Bindable var athlete: Athlete

    @Environment(\.modelContext) private var context
    @State private var editing: TrainingLimit?
    @State private var adding = false

    var body: some View {
        Form {
            scene
            Section(label: "You") {
                LabeledContent("Name") {
                    TextField("Name", text: $athlete.displayName, prompt: Text("Optional"))
                        .textContentType(.name)
                        // A name has no spelling to check, and a double tap on one held the screen while iOS guessed.
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(Palette.ink2)
                        .onSubmit(saveName)
                }
                Picker("Born", selection: $athlete.birthYear) {
                    Text("Not set").tag(Int?.none)
                    ForEach(ProfileScreen.birthYears, id: \.self) { Text(verbatim: "\($0)").tag(Int?.some($0)) }
                }
                .tint(Palette.ink2)
                Picker("Sex", selection: $athlete.sex) {
                    Text("Not set").tag(String?.none)
                    Text("Female").tag(String?.some("female"))
                    Text("Male").tag(String?.some("male"))
                    Text("Other").tag(String?.some("other"))
                }
                .tint(Palette.ink2)
            }
            goalSection
            Section(label: "Experience") {
                Picker("Experience", selection: experience) {
                    ForEach(Experience.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            scheduleSection
            limitsSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: athlete.birthYear) { save() }
        .onChange(of: athlete.sex) { save() }
        .onChange(of: athlete.sessionMinutes) { save() }
        .onDisappear(perform: saveName)
        .sheet(item: $editing) { limit in
            LimitEditorSheet(
                limit: limit,
                onSave: { Profile(context: context).save($0, for: athlete) },
                onRemove: { Profile(context: context).remove(limit, from: athlete) }
            )
        }
        .sheet(isPresented: $adding) {
            LimitEditorSheet(limit: nil, onSave: { Profile(context: context).save($0, for: athlete) })
        }
    }

    private var goalSection: some View {
        Section {
            NavigationLink {
                GoalScreen(goal: goal)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    if athlete.basicsAnswered {
                        Text(verbatim: athlete.goal.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(verbatim: athlete.goal.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    } else {
                        Text("What are you training for?").foregroundStyle(Palette.ink)
                    }
                }
                .padding(.vertical, 2)
            }
            TextField(
                "In your own words", text: goalNote, prompt: Text(verbatim: SettingsScreen.goalExample(.current)),
                axis: .vertical
            )
        } header: {
            SectionLabel("Goal")
        } footer: {
            Text("Your words go to your AI with the goal.")
        }
    }

    private var scheduleSection: some View {
        Section(label: "Schedule") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Training days").foregroundStyle(Palette.ink)
                ToggleStrip(
                    items: Weekday.allCases, selected: athlete.trainingDays,
                    letter: { String($0.short.prefix(1)) }, name: { $0.name }
                ) { days in
                    athlete.trainingDays = days
                    save()
                    WorkoutReminders.update(in: context)
                }
                .inFixedShape()
            }
            .padding(.vertical, Space.s1)
            Picker("Time per workout", selection: $athlete.sessionMinutes) {
                Text("Not set").tag(Int?.none)
                ForEach([30, 45, 60, 75, 90, 120], id: \.self) { Text(verbatim: "\($0) min").tag(Int?.some($0)) }
            }
            .tint(Palette.ink2)
        }
    }

    private var limitsSection: some View {
        Section {
            ForEach(athlete.limits) { limit in
                Button {
                    editing = limit
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: limit.area).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            if limit.note != limit.area {
                                Text(verbatim: limit.note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                        Spacer(minLength: 0)
                        Chevron()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Edit", systemImage: "pencil") { editing = limit }
                    Button("Remove", systemImage: "trash", role: .destructive) {
                        Profile(context: context).remove(limit, from: athlete)
                    }
                }
            }
            Button {
                adding = true
            } label: {
                HStack(spacing: Space.s3) {
                    RowIcon("plus")
                    Text("Add a limit or injury").fontWeight(.semibold).foregroundStyle(.tint)
                }
            }
        } header: {
            SectionLabel("Work around")
        } footer: {
            Text("New programs and swaps avoid lifts that load it. Every AI you connect reads it too.")
        }
    }
}

extension ProfileScreen {
    private func saveName() {
        athlete.displayName = String(athlete.displayName.trimmingCharacters(in: .whitespaces).prefix(40))
        save()
    }

    private func save() {
        Profile(context: context).save()
    }

    /// Nothing is picked until the lifter answers; either answer counts, with the other in view beside it.
    private var goal: Binding<Goal?> {
        Binding(
            get: { athlete.basicsAnswered ? athlete.goal : nil },
            set: { if let picked = $0 { answer(picked, athlete.experience) } }
        )
    }

    private var experience: Binding<Experience?> {
        Binding(
            get: { athlete.basicsAnswered ? athlete.experience : nil },
            set: { if let picked = $0 { answer(athlete.goal, picked) } }
        )
    }

    private func answer(_ goal: Goal, _ experience: Experience) {
        Profile(context: context).answer(goal: goal, experience: experience, for: athlete)
    }

    private var goalNote: Binding<String> {
        Binding(
            get: { athlete.goalNote ?? "" },
            set: { athlete.goalNote = $0.isEmpty ? nil : String($0.prefix(280)) }
        )
    }

    /// Ages 13 to 90, newest first.
    static var birthYears: [Int] {
        let year = Calendar.current.component(.year, from: .now)
        return Array(stride(from: year - 13, through: year - 90, by: -1))
    }

    /// The lift the lifter's goal is about.
    fileprivate var scene: some View {
        SceneSection(
            SceneCard(
                athlete.goal.liftID,
                title: athlete.basicsAnswered ? Text(verbatim: athlete.goal.title) : Text("About you"),
                detail: Text(
                    verbatim: SettingsScreen.profileSummary(
                        goal: nil, experience: athlete.basicsAnswered ? athlete.experience : nil,
                        days: athlete.trainingDays.count))))
    }
}
