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
                    ForEach(pinned) { item in
                        PinnedRow(title: title(item)) { mark(item) }
                    }
                    .onMove { from, to in
                        var next = pinned
                        next.move(fromOffsets: from, toOffset: to)
                        onChange(Self.merge(next, into: items))
                    }
                    .onDelete { offsets in
                        let gone = Set(offsets.map { pinned[$0].id })
                        onChange(items.filter { !gone.contains($0.id) })
                    }
                }
                if !addable.isEmpty {
                    Section("More") {
                        ForEach(addable, id: \.self) { type in
                            GalleryRow(type: type) { add(type) }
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

    private var pinned: [HomeItemRecord] { items.filter(\.isPinned) }

    /// Charts not pinned yet, ready ones first, each keeping the library's order.
    private var addable: [WidgetType] {
        let present = Set(items.flatMap(HomeStarter.widgetTypes))
        let facts = data.facts
        let open = WidgetType.allCases.filter {
            !present.contains($0) && !WidgetType.onWeekCard.contains($0) && !HomeStarter.retired.contains($0)
        }
        return open.filter { HomeStarter.isEligible($0, facts) } + open.filter { !HomeStarter.isEligible($0, facts) }
    }

    private func add(_ type: WidgetType) {
        let widget = BuiltInWidget(type: type)
        onChange(
            items + [.widget(id: "\(type.rawValue)-\(ULID.make())", size: HomeStarter.size(of: type), widget: widget)])
    }

    private func title(_ item: HomeItemRecord) -> String {
        switch item {
        case .widget(_, _, let widget): return widget.type.title
        case .stack(_, _, let widgets): return widgets.map(\.type.title).joined(separator: ", ")
        case .insight(_, _, let id): return insights[id.rawValue]?.record?.headline ?? String(localized: "Finding")
        case .aiStack: return String(localized: "Your AI")
        }
    }

    /// A widget's own picture; a finding is the AI's, so it keeps its sparkles.
    @ViewBuilder
    private func mark(_ item: HomeItemRecord) -> some View {
        switch item {
        case .widget(_, _, let widget): PinnedPicture(type: widget.type)
        case .stack(_, _, let widgets): PinnedPicture(type: widgets.first?.type ?? .records)
        case .insight, .aiStack: RowIcon("sparkles").frame(width: PinnedPicture.side)
        }
    }

    /// The pinned items in their new order, with the items Home keeps
    /// elsewhere (the AI stack, the week) where they were.
    static func merge(_ pinned: [HomeItemRecord], into items: [HomeItemRecord]) -> [HomeItemRecord] {
        var order = pinned.makeIterator()
        return items.map { item in item.isPinned ? (order.next() ?? item) : item }
    }
}

extension WidgetType {
    /// The week card at the top of Home draws these days, so Pinned never repeats them.
    static let onWeekCard: Set<WidgetType> = [.week, .calendar]
}

extension HomeItemRecord {
    /// A chart or finding under Pinned. The AI stack lives in Your progress and
    /// the week in its card at the top, so neither is pinned.
    var isPinned: Bool {
        switch self {
        case .aiStack: false
        case .widget(_, _, let widget): !WidgetType.onWeekCard.contains(widget.type)
        case .stack(_, _, let widgets): !widgets.allSatisfy { WidgetType.onWeekCard.contains($0.type) }
        case .insight: true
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

/// Set a goal: an estimated max on one of the lifter's lifts, or a bodyweight.
struct GoalSheet: View {
    let lifts: [HomeData.Lift]
    let onSave: (LifterGoalRecord.Target) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var exerciseID: String?
    @State private var load = ""

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        exerciseID ?? "bodyweight-squat", title: Text("Give yourself a number"),
                        detail: Text("Today shows how close you are."), size: .strip))
                Picker("Target", selection: $exerciseID) {
                    Text("Body weight").tag(String?.none)
                    ForEach(lifts, id: \.exerciseID) { lift in Text(lift.name).tag(Optional(lift.exerciseID)) }
                }
                TextField(WeightUnit.current == .kilograms ? "Kilograms" : "Pounds", text: $load).keyboardType(
                    .decimalPad)
            }
            .navigationTitle("Set a goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        guard let typed = typedLoad(load), typed > 0 else { return }
                        onSave(
                            .init(
                                kind: exerciseID == nil ? "bodyweight" : "e1rm", exerciseID: exerciseID, loadLb: typed)
                        )
                        dismiss()
                    }
                    .disabled(typedLoad(load) == nil)
                }
            }
        }
        .interactiveDismissDisabled(!load.isEmpty)
        .onAppear { exerciseID = lifts.first?.exerciseID }
    }
}
