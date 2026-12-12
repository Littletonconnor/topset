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
            Section(label: "You") {
                TextField("Name", text: $athlete.displayName)
                    .textContentType(.name)
                    .onSubmit(saveName)
                Picker("Born", selection: $athlete.birthYear) {
                    Text("Not set").tag(Int?.none)
                    ForEach(ProfileScreen.birthYears, id: \.self) { Text(verbatim: "\($0)").tag(Int?.some($0)) }
                }
                    .tint(Palette.ink2)
            }
            Section {
                ForEach(Goal.allCases, id: \.self) { goal in
                    ChoiceRow(goal.title, detail: goal.detail, isSelected: athlete.goal == goal) {
                        athlete.goal = goal
                    }
                }
                TextField("In your own words", text: goalNote, prompt: Text("Bench 275 by summer"), axis: .vertical)
            } header: {
                SectionLabel("Goal")
            } footer: {
                Text("Your words go to your AI with the goal.")
            }
            Section(label: "Experience") {
                Picker("Experience", selection: $athlete.experience) {
                    ForEach(Experience.allCases, id: \.self) { Text($0.title).tag($0) }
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
        .onChange(of: athlete.goal) { save() }
        .onChange(of: athlete.experience) { save() }
        .onChange(of: athlete.birthYear) { save() }
        .onChange(of: athlete.sessionMinutes) { save() }
        .onDisappear(perform: saveName)
        .sheet(item: $editing) { limit in
            LimitEditorSheet(limit: limit) { Profile(context: context).save($0, for: athlete) }
        }
        .sheet(isPresented: $adding) {
            LimitEditorSheet(limit: nil) { Profile(context: context).save($0, for: athlete) }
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
                    WorkoutReminders.update(for: athlete)
                }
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
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: limit.area).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if limit.note != limit.area {
                        Text(verbatim: limit.note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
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
                    Text("Add a limit or injury").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                }
            }
        } header: {
            SectionLabel("Work around")
        } footer: {
            Text(
                "Every connected AI reads these before it suggests an exercise. Press and hold one to edit or remove it."
            )
        }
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

    private func saveName() {
        athlete.displayName = String(athlete.displayName.trimmingCharacters(in: .whitespaces).prefix(40))
        save()
    }

    private func save() {
        Profile(context: context).save()
    }
}
