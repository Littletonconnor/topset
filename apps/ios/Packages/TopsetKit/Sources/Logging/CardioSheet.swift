import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Start any cardio: the lifter's own four kinds as pictures, then every other
/// kind by group, and a search. Tapping one starts it after a 3-2-1. Nothing to
/// type: Topset tracks what it can measure from there, and each picture says how
/// far or how long it went last time. Cardio nothing recorded can still be typed in from Add past cardio.
public struct CardioSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var search = ""
    @State private var lastTimes = CardioLastTimes()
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
                // Lazy: every kind has a drawing, and the sheet must not wait for the ones below the screen.
                LazyVStack(alignment: .leading, spacing: Space.s4) {
                    if search.isEmpty {
                        tiles
                        pastRow
                    }
                    CardioKindList(search: search, groups: choices.others, onPick: start)
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s6)
            }
            .task { lastTimes = await CardioLastTimes.load(from: context.container) }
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
        StartTile(kind.title, detail: lastTimes.text(for: kind), exerciseID: kind.exerciseID) { start(kind) }
            .accessibilityHint("Starts after three seconds")
    }

    /// A row like the kinds below it; its chevron says it opens a form where they start.
    private var pastRow: some View {
        Button {
            dismiss()
            onPast()
        } label: {
            HStack(spacing: Space.s3) {
                RowIcon("calendar.badge.plus", prominent: true).frame(width: 38)
                Text("Add past cardio").font(.topsetBody).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }

    private func start(_ kind: CardioActivity) {
        memory.choose(kind)
        dismiss()
        onStart(kind)
    }
}
