import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Every change before it is saved, grouped by day, with what it does to
/// weekly sets per muscle. Back keeps editing; the one action saves.
struct ReviewChangesScreen: View {
    let draft: PlanDraft
    let title: String
    let detail: String
    let saveTitle: LocalizedStringKey
    let onSave: () -> Void

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            ForEach(groups, id: \.location) { group in
                Section {
                    ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                        DiffItemRow(item: item).listRowBackground(Palette.surface1)
                    }
                } header: {
                    Text(verbatim: group.location)
                }
            }
            if !volumeChanges.isEmpty {
                Section("Sets per muscle, per week") {
                    VolumeBars(rows: volumeChanges, before: before).listRowBackground(Palette.surface1)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Review changes")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(saveTitle, action: onSave)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    /// Changes by where they happen, in the order they first appear.
    private var groups: [(location: String, items: [DiffItem])] {
        var groups: [(location: String, items: [DiffItem])] = []
        for item in draft.changes {
            if let index = groups.firstIndex(where: { $0.location == item.location }) {
                groups[index].items.append(item)
            } else {
                groups.append((item.location, [item]))
            }
        }
        return groups
    }

    private var before: [MuscleGroup: Double] {
        let rows = PlanVolume.weekly(draft.original?.days ?? []) { Catalog.exercise($0)?.input }
        return Dictionary(rows.map { ($0.group, $0.sets) }, uniquingKeysWith: { first, _ in first })
    }

    /// Only the groups whose weekly sets moved.
    private var volumeChanges: [PlanVolume.Row] {
        let earlier = before
        return PlanVolume.weekly(draft.plan.days) { Catalog.exercise($0)?.input }
            .filter { earlier[$0.group] != $0.sets }
    }
}

/// A diff item as a change row: added, removed, or from → to.
struct DiffItemRow: View {
    let item: DiffItem

    var body: some View {
        switch item.kind {
        case .added, .dayAdded: ChangeRow(.added, from: nil, to: item.to)
        case .removed, .dayRemoved, .skipped: ChangeRow(.removed, from: item.from, to: nil)
        default: ChangeRow(.changed, from: item.from, to: item.to)
        }
    }
}
