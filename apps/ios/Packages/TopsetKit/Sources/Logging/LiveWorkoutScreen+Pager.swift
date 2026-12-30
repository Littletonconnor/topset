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
        let shown: WorkoutExercise.ID? = shownRow(rows, progress)?.id
        return ScrollViewReader { proxy in
            pages(rows, shown: shown)
                // A lift moved in the strip, or the screen came back: the scroll
                // view keeps its offset, not its page, so the page there could be
                // another lift's while `pageID` still names this one. Put it back.
                .onChange(of: rows.map(\.id)) { was, now in
                    if ExerciseRow.isReorder(from: was, to: now) { realign(shown, proxy) }
                }
                .onAppear { realign(shown, proxy) }
                .task(id: shown) { await holdPage(on: shown, in: rows, proxy) }
        }
    }

    private func pages(_ rows: [ExerciseRow], shown: WorkoutExercise.ID?) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                if rows.isEmpty {
                    // No lifts yet: one page, so a change your AI has waiting still shows.
                    liftPage(nil)
                        .containerRelativeFrame(.horizontal)
                } else {
                    ForEach(rows) { row in
                        liftPage(row)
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
        .onScrollGeometryChange(for: Int?.self) {
            PagerPlace.page($0)
        } action: { _, page in
            pagerPlace.page = page
        }
        .onScrollPhaseChange { _, phase in pagerPlace.moved(phase) }
        .onChange(of: shown, initial: true) { _, id in follow(id, in: rows) }
        .onChange(of: pageID) { _, id in
            // A swipe landed on another lift: open it. The pager setting it from `open` matches already, unless
            // another lift opened in the same moment: the page has gone on to that one, and `id` is old news.
            // Opening it again would swap the two lifts back and forth for good.
            if let id, id == pageID, id != shown { open = id }
        }
    }

    /// Scrolls straight to the page of the lift on screen, with no slide.
    private func realign(_ id: WorkoutExercise.ID?, _ proxy: ScrollViewProxy) {
        guard let id else { return }
        pageID = id
        proxy.scrollTo(id, anchor: .leading)
    }

    /// Now and then SwiftUI drops the slide to the next lift: `pageID` moves and
    /// the page doesn't, so the strip names one lift and the finished one stays
    /// under it with nothing to log. Once the slide has had its time, the page
    /// is looked at and put right, unless the lifter has swiped since.
    private func holdPage(on id: WorkoutExercise.ID?, in rows: [ExerciseRow], _ proxy: ScrollViewProxy) async {
        guard let index = rows.firstIndex(where: { $0.id == id }) else { return }
        pagerPlace.startFollowing()
        for _ in 0..<3 {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, pagerPlace.isAway(from: index) else { return }
            Diagnostics.note("lift page put back", area: "workout")
            realign(id, proxy)
        }
    }

    /// One lift's page, scrolling up and down under the strip.
    private func liftPage(_ row: ExerciseRow?) -> some View {
        LiftScroll(
            typingID: shownTyping?.set.id, askedID: row?.askedAbout?.id, putKeypadAway: putKeypadAway
        ) {
            page(row)
        }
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
