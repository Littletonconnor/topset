import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A gym › Equipment: everything a gym can have, in groups, each a tap to
/// tick, with a search, and the lifter's own additions first. Programs, swaps
/// and every connected AI go by what is ticked here.
struct GymEquipmentScreen: View {
    @Bindable var gym: Gym

    @Environment(\.modelContext) private var context
    /// What is ticked. Kept here so a tap redraws without reading the gym's list again.
    @State private var kit: Set<String>
    @State private var query = ""
    /// The groups the search leaves, worked out once per keystroke, never on a tap.
    @State private var found = EquipmentList.sections
    @State private var naming = false
    @State private var newName = ""

    init(gym: Gym) {
        self.gym = gym
        _kit = State(initialValue: gym.kit)
    }

    var body: some View {
        List {
            if query.isEmpty {
                SceneSection(
                    SceneCard(
                        "sled-push",
                        title: Text("\(EquipmentList.owned(in: kit)) of \(EquipmentList.count) at \(gym.name)"),
                        detail: Text("Your lifts and swaps use what you tick")))
            }
            if query.isEmpty || found.isEmpty { ownSection }
            ForEach(found) { group in
                Section {
                    ForEach(group.items) { item in
                        ChoiceRow(item.name, isSelected: kit.contains(item.id)) { toggle(item.id) }
                    }
                } header: {
                    header(group)
                }
            }
            .listRowBackground(Palette.surface1)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .searchable(text: $query, prompt: "Search equipment")
        .onChange(of: query) { found = EquipmentList.search(query) }
        .navigationTitle("Equipment")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Add equipment", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Add") { addOwn(newName) }
        }
    }

    /// The lifter's own additions, then a row to add one: what they searched
    /// for when nothing on the list matches it.
    private var ownSection: some View {
        Section {
            ForEach(gym.ownEquipment, id: \.self) { name in
                Text(verbatim: name)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .contextMenu {
                        Button("Remove", systemImage: "trash", role: .destructive) { removeOwn(name) }
                    }
            }
            .onDelete { offsets in
                offsets.map { gym.ownEquipment[$0] }.forEach(removeOwn)
            }
            Button {
                if query.isEmpty {
                    newName = ""
                    naming = true
                } else {
                    addOwn(query)
                }
            } label: {
                HStack(spacing: Space.s3) {
                    RowIcon("plus")
                    addLabel.fontWeight(.semibold).foregroundStyle(.tint)
                }
            }
        } header: {
            SectionLabel("Your own")
        }
        .listRowBackground(Palette.surface1)
    }

    private var addLabel: Text {
        query.isEmpty ? Text("Add equipment") : Text("Add “\(query)”")
    }

    /// The group's name, and one tap to tick or clear all of it.
    private func header(_ group: EquipmentList.Section) -> some View {
        let ids = Set(group.items.map(\.id))
        let all = kit.isSuperset(of: ids)
        return HStack {
            SectionLabel(verbatim: group.title)
            Spacer()
            Button(all ? "Clear" : "Select all") {
                save(all ? kit.subtracting(ids) : kit.union(ids))
            }
            .font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(Palette.accentText)
            .accessibilityLabel(all ? Text("Clear \(group.title)") : Text("Select all \(group.title)"))
        }
    }

    private func toggle(_ id: String) {
        save(kit.symmetricDifference([id]))
    }

    private func save(_ picked: Set<String>) {
        kit = picked
        gym.kit = picked
        Profile(context: context).save()
    }

    private func addOwn(_ name: String) {
        gym.addOwnEquipment(name)
        query = ""
        Profile(context: context).save()
    }

    private func removeOwn(_ name: String) {
        gym.ownEquipment.removeAll { $0 == name }
        Profile(context: context).save()
    }
}
