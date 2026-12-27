import Contracts
import DesignSystem
import Store
import SwiftUI
import Training
import UIKit

/// Edit Pinned, as Health's Edit Pinned: the lifter's pinned charts in
/// order, to drag or delete, and every other chart under them to add with
/// one tap. Ready charts come first. Each change writes to the phone at once
/// and the sheet stays open, so several go on in one visit.
struct EditPinnedSheet: View {
    let data: HomeData
    let items: [HomeItemRecord]
    /// The lifter's pinned findings, by insight id, for their rows' names.
    let insights: [String: HomeInsight]
    let onChange: ([HomeItemRecord]) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Pinned") {
                    ForEach(items) { item in
                        PinnedRow(title: title(item)) { mark(item) }
                    }
                    .onMove { from, to in
                        var next = items
                        next.move(fromOffsets: from, toOffset: to)
                        onChange(next)
                    }
                    .onDelete { offsets in
                        let gone = Set(offsets.map { items[$0].id })
                        onChange(items.filter { !gone.contains($0.id) })
                    }
                }
                if !addable.isEmpty {
                    Section("More") {
                        ForEach(addable, id: \.self) { type in
                            GalleryRow(type: type) { onChange(items + [HomeStarter.item(type)]) }
                        }
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Edit Pinned")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                }
            }
        }
    }

    /// Charts not pinned yet, ready ones first, each keeping the library's order.
    private var addable: [WidgetType] {
        let present = HomeStarter.types(items)
        let facts = data.facts
        let open = WidgetType.allCases.filter { !present.contains($0) }
        return open.filter { HomeStarter.isEligible($0, facts) } + open.filter { !HomeStarter.isEligible($0, facts) }
    }

    private func title(_ item: HomeItemRecord) -> String {
        switch item {
        case .widget(_, let type): type.title
        case .insight(_, let id): insights[id.rawValue]?.record?.headline ?? String(localized: "Finding")
        }
    }

    /// A chart's own picture; a finding is the AI's, so it keeps its sparkles.
    @ViewBuilder
    private func mark(_ item: HomeItemRecord) -> some View {
        switch item {
        case .widget(_, let type): PinnedPicture(type: type)
        case .insight: RowIcon("sparkles").frame(width: PinnedPicture.side)
        }
    }
}

/// One chart to add under Edit Pinned: its picture, its name and its question.
struct GalleryRow: View {
    let type: WidgetType
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                PinnedPicture(type: type)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: type.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: type.question).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer()
                Image(systemName: "plus.circle").font(.title3).foregroundStyle(Palette.accentText)
            }
        }
        .accessibilityHint(Text("Adds it to Today"))
    }
}
