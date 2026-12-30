import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Type a HIIT workout's next move and tap its picture. With nothing typed it offers the moves of the lifter's
/// last HIIT workouts, or a few that suit one. A name the catalog doesn't have becomes the lifter's own exercise.
struct MovePicker: View {
    /// The names already in the workout, so each one added is seen to land.
    var added: [String] = []
    let onPick: (MovePick) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var typed = ""
    /// Matches for the typed name, worked out once per keystroke rather than in `body`.
    @State private var results: [CatalogExercise] = []
    /// Each move of the lifter's HIIT workouts, as last done.
    @State private var recent: [HIITMove] = []
    @State private var starters: [HIITMove] = []
    @FocusState private var isTyping: Bool

    /// As many pictures as a lifter looks through before typing another letter.
    private static let most = 11
    private static let mark: CGFloat = 38

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                TextField("Type a move", text: $typed)
                    .font(.topsetLargeTitle)
                    .submitLabel(.done)
                    .autocorrectionDisabled()
                    .focused($isTyping)
                if typed.isEmpty, !added.isEmpty {
                    DottedText(verbatim: added.joined(separator: " · ")).font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                if name.isEmpty { offered } else { found }
            }
            .padding(Space.s4)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.bg)
        .onAppear(perform: begin)
        .onChange(of: typed) { search() }
    }

    private var name: String { typed.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var offered: some View {
        LazyVGrid(columns: columns, spacing: Space.s3) {
            ForEach(recent.isEmpty ? starters : recent) { move in
                card(move, detail: recent.isEmpty ? nil : move.detail, size: .half)
            }
        }
    }

    @ViewBuilder private var found: some View {
        let moves = results.map(move)
        if let first = moves.first { card(first, detail: last(first), size: .wide(150)) }
        LazyVGrid(columns: columns, spacing: Space.s3) {
            ForEach(moves.dropFirst()) { card($0, detail: last($0), size: .half) }
            if !hasExactName { own }
        }
    }

    /// The typed name as an exercise of the lifter's own.
    private var own: some View {
        Button {
            pick(MovePick(newName: name))
        } label: {
            MoveCard(
                String(localized: "My own"), detail: "“\(name)”", drawing: MovePick(newName: name).drawing, size: .half
            )
            .overlay(alignment: .bottomLeading) { plus }
        }
        .buttonStyle(.plain)
    }

    /// A drawing of a button: the whole card taps.
    private var plus: some View {
        Image(systemName: "plus")
            .font(.topsetHeadline)
            .foregroundStyle(Palette.accentText)
            .inFixedShape()
            .frame(width: Self.mark, height: Self.mark)
            .background(.white, in: .circle)
            .padding(Space.s3)
            .accessibilityHidden(true)
    }

    private func card(_ move: HIITMove, detail: String?, size: MoveCard.Size) -> some View {
        Button {
            pick(MovePick(move))
        } label: {
            MoveCard(move.name, detail: detail, drawing: move.exerciseID, size: size)
        }
        .buttonStyle(.plain)
    }

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Space.s3, alignment: .top),
            count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    /// The exercise as last done, or as new.
    private func move(_ exercise: CatalogExercise) -> HIITMove {
        recent.first { $0.exerciseID == exercise.id } ?? HIITMove(exercise)
    }

    private func last(_ move: HIITMove) -> String? {
        recent.contains(move) ? String(localized: "\(move.detail) last time") : nil
    }

    private var hasExactName: Bool {
        results.contains { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }
    }

    private func begin() {
        recent = RecentHIIT.moves(in: context)
        starters = HIITMove.starters(in: Profile(context: context).gymLifts)
        isTyping = true
    }

    /// The gym's lifts, then those taken out of it that match when none of its own do.
    private func search() {
        guard !name.isEmpty else {
            results = []
            return
        }
        let gym = Profile(context: context).gymLifts
        let found = gym.search(name, own: Catalog.customExercises)
        results = Array((found.lifts + found.removed).prefix(Self.most))
    }

    private func pick(_ pick: MovePick) {
        typed = ""
        onPick(pick)
    }
}
