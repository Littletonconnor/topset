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
            ForEach(draft.changeGroups, id: \.location) { group in
                Section {
                    ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                        DiffItemRow(item: item).listRowBackground(Palette.surface1)
                    }
                } header: {
                    SectionLabel(verbatim: group.location)
                }
            }
            if !draft.volumeChanges.isEmpty {
                Section(label: "Sets per muscle, per week") {
                    VolumeBars(rows: draft.volumeChanges, before: draft.volumeBefore).listRowBackground(
                        Palette.surface1)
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
