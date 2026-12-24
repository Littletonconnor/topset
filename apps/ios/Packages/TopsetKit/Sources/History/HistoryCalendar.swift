import DesignSystem
import Store
import SwiftData
import SwiftUI

/// History's calendar, pushed from the calendar button: the month with the
/// days you trained in it; tap a day for what you lifted, then a lift for its
/// page. Swipe for the month before or after.
struct HistoryCalendar: View {
    /// Where the History tab pushes it.
    struct Route: Hashable {
        /// When Today asked for it, so asking again opens a fresh one on this month.
        var asked: Date?
    }

    /// The first day of the month on screen; the pager scrolls to it and sets it.
    @State private var page: Date? = HistoryMonths.start(of: .now)
    /// The latest finished workout, to tell a new lifter from a month off.
    @Query private var latest: [Workout]
    /// The first finished workout, where the months start.
    @Query private var earliest: [Workout]
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets.
    private let links: PastWorkoutLinks

    init(onAgain: @escaping (Workout) -> Void, links: PastWorkoutLinks) {
        self.links = links
        self.onAgain = onAgain
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        _latest = Query(newest)
        var oldest = WorkoutQuery.completed()
        oldest.sortBy = [SortDescriptor(\.startedAt)]
        oldest.fetchLimit = 1
        _earliest = Query(oldest)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s4) {
                SceneCard(
                    latest.first?.orderedExercises.first?.exerciseID ?? "back-squat",
                    title: Text("Every day you trained"), size: .strip
                )
                .padding(.horizontal, Space.s4)
                pager
            }
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Calendar")
    }

    /// Every month from the first workout's to this one.
    private var months: [Date] {
        HistoryMonths.list(from: earliest.first?.startedAt, to: .now)
    }

    /// The months side by side, the way Photos and Weather page: the month
    /// follows the finger and settles on the one before or after when let
    /// go. It spans the screen, so a month slides off its edge, not the card's.
    private var pager: some View {
        let months = self.months
        return ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(months, id: \.self) { start in
                    MonthView(
                        month: start, isNew: latest.isEmpty, hasEarlier: start != months.first, onMove: move,
                        onAgain: onAgain, links: links
                    )
                    .padding(.horizontal, Space.s4)
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.trailing)
        .scrollPosition(id: $page)
        .cue(.selection, trigger: page)
    }

    /// Moves by whole months, never past this one or before the first. The
    /// month next door slides in, as a swipe would; Today, further off, jumps.
    private func move(_ by: Int) {
        let months = self.months
        let shown = months.firstIndex(of: page ?? HistoryMonths.start(of: .now)) ?? months.count - 1
        let target = min(max(shown + by, 0), months.count - 1)
        guard target != shown, months.indices.contains(target) else { return }
        if abs(target - shown) == 1 {
            Motion.animate(.scroll) { page = months[target] }
        } else {
            page = months[target]
        }
    }
}
