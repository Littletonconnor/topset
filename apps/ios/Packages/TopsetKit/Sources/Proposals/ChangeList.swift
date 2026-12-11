import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Exactly what changes, grouped by where, as the server worked it out.
struct ChangeList: View {
    let diff: ProposalDiff

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            ForEach(groups, id: \.location) { group in
                VStack(alignment: .leading, spacing: Space.s2) {
                    SectionLabel(verbatim: group.location)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                            row(item)
                        }
                    }
                    .padding(Space.s4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
                }
            }
            if let unchanged = diff.unchanged {
                Text(verbatim: unchanged).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
    }

    @ViewBuilder
    private func row(_ item: DiffItem) -> some View {
        switch item.kind {
        case .added, .dayAdded: ChangeRow(.added, from: nil, to: item.to)
        case .removed, .dayRemoved, .skipped: ChangeRow(.removed, from: item.from, to: nil)
        default: ChangeRow(.changed, from: item.from, to: item.to)
        }
    }

    private var groups: [(location: String, items: [DiffItem])] {
        var groups: [(location: String, items: [DiffItem])] = []
        for item in diff.items {
            if let index = groups.firstIndex(where: { $0.location == item.location }) {
                groups[index].items.append(item)
            } else {
                groups.append((item.location, [item]))
            }
        }
        return groups
    }
}
