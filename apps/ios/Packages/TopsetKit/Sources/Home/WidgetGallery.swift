import Contracts
import DesignSystem
import Store
import SwiftUI
import Training
import UIKit

/// Add widgets: every built-in widget with the question it answers, the
/// ones already on Home marked, and the ones that have enough data first.
/// Each tap adds or removes one at once and the sheet stays open, so several
/// go on in one visit; Done closes it. The AI stack can be added back here too.
struct WidgetGallery: View {
    let data: HomeData
    let present: Set<WidgetType>
    let hasAIStack: Bool
    let onAdd: (HomeItemRecord) -> Void
    let onRemove: (WidgetType) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if !hasAIStack {
                    Section {
                        GalleryRow(
                            title: "Your AI", question: "Findings from Claude, ChatGPT or another AI you connect",
                            image: "sparkles", added: false
                        ) {
                            onAdd(.aiStack(id: "ai", size: .medium))
                        }
                    }
                }
                Section("Widgets") {
                    ForEach(ordered, id: \.self) { type in
                        GalleryRow(
                            title: type.title, question: type.question, image: type.systemImage,
                            added: present.contains(type)
                        ) {
                            toggle(type)
                        }
                    }
                }
            }
            .navigationTitle("Add widgets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.buttonStyle(.glassProminent)
                }
            }
        }
    }

    /// Ready widgets first, then the rest; each keeps the library's order.
    private var ordered: [WidgetType] {
        let facts = data.facts
        return WidgetType.allCases.filter { HomeStarter.isEligible($0, facts) }
            + WidgetType.allCases.filter { !HomeStarter.isEligible($0, facts) }
    }

    private func toggle(_ type: WidgetType) {
        if present.contains(type) {
            onRemove(type)
            return
        }
        let widget = BuiltInWidget(type: type, exerciseID: type == .strength ? data.mainLift : nil)
        onAdd(.widget(id: "\(type.rawValue)-\(ULID.make())", size: HomeStarter.size(of: type), widget: widget))
    }
}

/// One widget in the gallery: its name, its question, and whether it is on Home.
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
                Image(glyph: added ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title3)
                    .foregroundStyle(Palette.accentText)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .accessibilityValue(added ? Text("On Home") : Text(""))
        .accessibilityHint(added ? Text("Removes it from Home") : Text("Adds it to Home"))
        .sensoryFeedback(.selection, trigger: added)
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
