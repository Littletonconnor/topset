import DesignSystem
import Store
import SwiftUI

/// The lifts side by side as pages, the way Photos and Weather page: the
/// page follows the finger and settles on the next or previous lift when let
/// go. Each page scrolls up and down on its own.
extension LiveWorkoutScreen {
    /// Every lift and superset as a page in one paging scroll view. `open`
    /// stays the lift on screen: a swipe sets it, and when the strip, a
    /// logged last set or an edit sets it, the pager follows.
    func pager(_ progress: WorkoutProgress) -> some View {
        let rows: [ExerciseRow] = ExerciseRow.rows(progress.blocks)
        let count: Int = rows.count
        let shown: WorkoutExercise.ID? = shownRow(rows, progress)?.id
        return ScrollViewReader { proxy in
            pages(rows, count: count, shown: shown)
                // A lift moved in the strip, or the screen came back: the scroll
                // view keeps its offset, not its page, so the page there could be
                // another lift's while `pageID` still names this one. Put it back.
                .onChange(of: rows.map(\.id)) { was, now in
                    if ExerciseRow.isReorder(from: was, to: now) { realign(shown, proxy) }
                }
                .onAppear { realign(shown, proxy) }
        }
    }

    private func pages(_ rows: [ExerciseRow], count: Int, shown: WorkoutExercise.ID?) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                if rows.isEmpty {
                    // No lifts yet: one page, so a change your AI has waiting still shows.
                    liftPage(nil, count: 0)
                        .containerRelativeFrame(.horizontal)
                } else {
                    ForEach(rows) { row in
                        liftPage(row, count: count)
                            .containerRelativeFrame(.horizontal)
                    }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        // A display with its clock at the side leaves room there, and a scroll
        // view draws into it: the next lift must not show behind the clock.
        .clipShape(BetweenSides())
        .scrollPosition(id: $pageID)
        .onChange(of: shown, initial: true) { _, id in follow(id, in: rows) }
        .onChange(of: pageID) { _, id in
            // A swipe landed on another lift: open it. The pager setting it from `open` matches already.
            if let id, id != shown { open = id }
        }
    }

    /// Scrolls straight to the page of the lift on screen, with no slide.
    private func realign(_ id: WorkoutExercise.ID?, _ proxy: ScrollViewProxy) {
        guard let id else { return }
        pageID = id
        proxy.scrollTo(id, anchor: .leading)
    }

    /// One lift's page, scrolling up and down under the strip.
    private func liftPage(_ row: ExerciseRow?, count: Int) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                page(row, count: count)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s8)
                    // A tap on the page, off any field or button, puts the keypad away.
                    .contentShape(.rect)
                    .onTapGesture { putKeypadAway() }
            }
            .scrollIndicators(.hidden)
            // Scrolling the page puts the keypad away, as Messages does with its keyboard.
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { putKeypadAway() }
            }
            // Content passing under the strip stops at a crisp edge instead of showing through.
            .scrollEdgeEffectStyle(.hard, for: .top)
            // The set being typed stays in sight above the keypad, as a text
            // field does above the keyboard: when the keypad opens on a set or
            // moves to another, and again once the keypad has risen.
            .onChange(of: typing?.set.id) { showTypedSet(proxy) }
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentInsets.bottom) { was, now in
                if now > was { showTypedSet(proxy) }
            }
            // The check is at the foot of the set's card.
            .practiceScroll(to: .logSet) {
                if let id = firstToLog(row) { proxy.scrollTo(id, anchor: .bottom) }
            }
        }
    }

    private func firstToLog(_ row: ExerciseRow?) -> WorkoutSet.ID? {
        row?.entries.lazy.flatMap(\.sets).first { !$0.isLogged }?.id
    }

    /// Scrolls the page the least it takes to show the whole card of the set
    /// being typed; a card already in sight stays where it is.
    private func showTypedSet(_ proxy: ScrollViewProxy) {
        guard let id = typing?.set.id else { return }
        Motion.animate(.scroll) { proxy.scrollTo(id) }
    }

    /// Moves the pager to the row `open` is in: slides to a next-door lift,
    /// as a swipe would, and jumps to one further off rather than racing past
    /// every page between.
    private func follow(_ id: WorkoutExercise.ID?, in rows: [ExerciseRow]) {
        guard let id, id != pageID else { return }
        if ExerciseRow.isNeighbour(id, of: pageID, in: rows) {
            Motion.animate(.scroll) { pageID = id }
        } else {
            pageID = id
        }
    }
}

/// Clips at the sides only, so a page still scrolls under the bars above and below it.
nonisolated private struct BetweenSides: Shape {
    func path(in rect: CGRect) -> Path {
        Path(rect.insetBy(dx: 0, dy: -rect.height))
    }
}
