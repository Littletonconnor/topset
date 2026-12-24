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
        let last = kind == choices.last
        return Button {
            start(kind)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                LiftScene(kind.exerciseID, light: TrailLight(at: .now), across: 0.6)
                    .frame(height: 104)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: kind.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: kind.line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(Space.s3)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .overlay {
                if last { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 2) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(last ? .isSelected : [])
        .accessibilityHint("Starts after three seconds")
    }

    private func start(_ kind: CardioActivity) {
        memory.choose(kind)
        dismiss()
        onStart(kind)
    }
}
