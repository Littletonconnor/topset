import DesignSystem
import Store
import SwiftUI
import Training

/// Start any cardio: the lifter's own four kinds as pictures, then every other
/// kind by group, and a search. Tapping one starts it after a 3-2-1. Nothing to
/// type: Topset tracks what it can measure from there. The last kind has an
/// outline. Cardio nothing recorded can still be typed in from Add past cardio.
public struct CardioSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    private let choices: CardioChoices
    private let memory: CardioMemory
    private let onStart: (CardioActivity) -> Void
    private let onPast: () -> Void

    public init(
        memory: CardioMemory = CardioMemory(), onStart: @escaping (CardioActivity) -> Void,
        onPast: @escaping () -> Void
    ) {
        self.memory = memory
        choices = memory.choices
        self.onStart = onStart
        self.onPast = onPast
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    if search.isEmpty {
                        tiles
                        Button("Add past cardio") {
                            dismiss()
                            onPast()
                        }
                        .font(.topsetBody)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    }
                    CardioKindList(search: search, groups: choices.others, onPick: start)
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s6)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Palette.bg)
            .navigationTitle("Cardio")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: "Search cardio")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }

    private var tiles: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s3), GridItem(.flexible())], spacing: Space.s3) {
            ForEach(choices.tiles) { tile($0) }
        }
    }

    private func tile(_ kind: CardioActivity) -> some View {
        SceneTile(kind.title, detail: kind.line, exerciseID: kind.exerciseID, isLast: kind == choices.last) {
            start(kind)
        }
        .accessibilityHint("Starts after three seconds")
    }

    private func start(_ kind: CardioActivity) {
        memory.choose(kind)
        dismiss()
        onStart(kind)
    }
}
