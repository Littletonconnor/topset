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
    /// The Est. max card whose lifts are being chosen.
    @State private var choosing: String?

    var body: some View {
        NavigationStack {
            List {
                Section("Pinned") {
                    ForEach(pinned) { item in
                        PinnedRow(
                            title: title(item), systemImage: systemImage(item), opens: item.strengthWidget != nil,
                            open: { choosing = item.id })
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
                    Section("More charts") {
                        ForEach(addable, id: \.self) { type in
                            GalleryRow(
                                title: type.title, question: type.question, image: type.systemImage, added: false
                            ) {
                                add(type)
                            }
                        }
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationDestination(item: $choosing) { chooseLifts($0) }
            .navigationTitle("Edit Pinned")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }.buttonStyle(.glassProminent)
                }
            }
        }
    }

    private var pinned: [HomeItemRecord] { items.filter(\.isPinned) }

    @ViewBuilder
    private func chooseLifts(_ id: String) -> some View {
        if let widget = items.first(where: { $0.id == id })?.strengthWidget {
            ChooseLiftsList(data: data, widget: widget) { ids in
                onChange(items.map { $0.id == id ? $0.choosingLifts(ids) : $0 })
            }
        }
    }

    /// Charts not pinned yet, ready ones first, each keeping the library's order.
    private var addable: [WidgetType] {
        let present = Set(items.flatMap(HomeStarter.widgetTypes))
        let facts = data.facts
        let open = WidgetType.allCases.filter { !present.contains($0) && !WidgetType.onWeekCard.contains($0) }
        return open.filter { HomeStarter.isEligible($0, facts) } + open.filter { !HomeStarter.isEligible($0, facts) }
    }

    private func add(_ type: WidgetType) {
        let widget = BuiltInWidget(type: type)
        onChange(
            items + [.widget(id: "\(type.rawValue)-\(ULID.make())", size: HomeStarter.size(of: type), widget: widget)])
    }

    private func title(_ item: HomeItemRecord) -> String {
        switch item {
        case .widget(_, _, let widget):
            let lifts = widget.type == .strength ? data.strengthLifts(widget) : []
            if !lifts.isEmpty {
                let names = lifts.map { LiftTrends.shortName($0.name) }.formatted(.list(type: .and))
                return "\(widget.type.title) · \(names)"
            }
            return widget.type.title
        case .stack(_, _, let widgets): return widgets.map(\.type.title).joined(separator: ", ")
        case .insight(_, _, let id): return insights[id.rawValue]?.record?.headline ?? String(localized: "Finding")
        case .aiStack: return String(localized: "Your AI")
        }
    }

    private func systemImage(_ item: HomeItemRecord) -> String {
        switch item {
        case .widget(_, _, let widget): widget.type.systemImage
        case .stack(_, _, let widgets): widgets.first?.type.systemImage ?? "square.stack"
        case .insight, .aiStack: "sparkles"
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
    /// A chart or finding under Pinned. The AI stack lives in Highlights and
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

/// One chart to add under Edit Pinned: its name, its question, and whether it is on Home.
struct GalleryRow: View {
    let title: String
    let question: String
    let image: String
    let added: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                RowIcon(image)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(question).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer()
                Image(systemName: added ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title3)
                    .foregroundStyle(Palette.accentText)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .accessibilityValue(added ? Text("On Home") : Text(""))
        .accessibilityHint(added ? Text("Removes it from Home") : Text("Adds it to Home"))
        .cue(.selection, trigger: added)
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
                Picker("Target", selection: $exerciseID) {
                    Text("Bodyweight").tag(String?.none)
                    ForEach(lifts, id: \.exerciseID) { lift in Text(lift.name).tag(Optional(lift.exerciseID)) }
                }
                TextField(WeightUnit.current == .kilograms ? "Kilograms" : "Pounds", text: $load).keyboardType(
                    .decimalPad)
            }
            .navigationTitle("Set a goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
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
        .onAppear { exerciseID = lifts.first?.exerciseID }
    }
}
