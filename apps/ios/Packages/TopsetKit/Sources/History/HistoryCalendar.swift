import DesignSystem
import Store
import SwiftData
import SwiftUI

/// History's calendar, pushed from the calendar button: the month with the
/// days you trained in it; tap a day for its workouts under the calendar, then
/// one for its sets. Swipe or tap an arrow for the month before or after.
struct HistoryCalendar: View {
    /// Where the History tab pushes it.
    struct Route: Hashable {
        /// When Today asked for it, so asking again opens a fresh one on this month.
        var asked: Date?
    }

    /// The first day of the month on screen; the pager scrolls to it and sets it.
    @State private var page: Date? = HistoryMonths.start(of: .now)
    /// "December 2026": the month on screen, for the bar.
    @State private var name = ""
    /// The months whose name is under the bar.
    @State private var scrolled: Set<Date> = []
    /// The latest finished workout, to tell a new lifter from a month off.
    @Query private var latest: [Workout]
    /// The first finished workout, which the months reach back to.
    @Query private var earliest: [Workout]
    /// The programs, the changes made for one week only and the newest version: what tells that the plan changed,
    /// without reading a program's versions to find out.
    @Query private var programs: [Store.Program]
    @Query(ProgramQuery.standingOverrides()) private var overrides: [SessionOverride]
    @Query(ProgramQuery.newestVersion()) private var newestVersion: [ProgramVersion]
    @Environment(\.modelContext) private var context
    /// The page has slid in, so the months next door can be drawn.
    @State private var hasOpened = false
    /// What every month shows of the programs.
    @State private var plan = HistoryPlan()
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets.
    private let links: PastWorkoutLinks
    /// Opens a week of the running program, from a planned day.
    private let onWeek: (Int) -> Void

    init(onAgain: @escaping (Workout) -> Void, links: PastWorkoutLinks, onWeek: @escaping (Int) -> Void) {
        self.links = links
        self.onWeek = onWeek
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
        GeometryReader { proxy in
            let bars = proxy.safeAreaInsets
            pager(
                SkyPlace(top: bars.top, margin: bars.leading, width: proxy.size.width), bottom: bars.bottom)
        }
        .background(Palette.bg)
        .barTitle(name, isShown: scrolled.contains(shown))
        .onChange(of: shown, initial: true) { _, month in name = month.formatted(.dateTime.month(.wide).year()) }
        .onChange(of: planKey, initial: true) { _, key in
            plan = HistoryPlan(overrides: overrides, key: key, from: context)
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) { arrows }
        }
    }

    /// Changes when a program starts, stops, moves its first day or gets a new version, or a week's changes do.
    private var planKey: [String] {
        programs.map { "\($0.id):\($0.status.rawValue):\($0.startedOn):\($0.updatedAt.timeIntervalSince1970)" }.sorted()
            + overrides.map(\.id).sorted() + newestVersion.map(\.id)
    }

    /// The month on screen.
    private var shown: Date { page ?? HistoryMonths.start(of: .now) }

    /// A month at a time, and back to this one from any other.
    @ViewBuilder private var arrows: some View {
        let months = self.months
        let away = HistoryMonths.away(shown, from: .now)
        if away != 0 { Button("Today") { move(away) } }
        Button("Previous month", systemImage: "chevron.left") { move(-1) }.disabled(shown == months.first)
        Button("Next month", systemImage: "chevron.right") { move(1) }.disabled(shown == months.last)
    }

    /// The months either side of this one, back to the first workout's.
    private var months: [Date] {
        HistoryMonths.list(from: earliest.first?.startedAt, around: .now)
    }

    /// The months side by side, the way Photos and Weather page: the month
    /// follows the finger and settles on the one before or after when let
    /// go. It spans the screen, so a month slides off its edge, not the card's.
    private func pager(_ place: SkyPlace, bottom: CGFloat) -> some View {
        let months = self.months
        let current = months.firstIndex(of: HistoryMonths.start(of: .now)) ?? 0
        let opening = UnitPoint(x: HistoryMonths.position(of: current, in: months.count), y: 0)
        return ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(months, id: \.self) { start in
                    // A month is a whole page of its own, so the calendar opens with the one on screen alone.
                    Group {
                        if hasOpened || start == shown { month(start, place, bottom: bottom) } else { Color.clear }
                    }
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(opening)
        .scrollPosition(id: $page)
        .cue(.selection, trigger: page)
        // A swipe that comes before then draws them as it starts.
        .onScrollPhaseChange { _, phase in if phase != .idle { hasOpened = true } }
        .task {
            try? await Task.sleep(for: .milliseconds(700))
            hasOpened = true
        }
        .ignoresSafeArea(edges: .vertical)
    }

    private func month(_ start: Date, _ place: SkyPlace, bottom: CGFloat) -> some View {
        MonthView(
            month: start, isNew: latest.isEmpty, plan: plan, place: place, bottom: bottom,
            isShown: start == shown,
            onScrolled: { isUp in
                if isUp { scrolled.insert(start) } else { scrolled.remove(start) }
            }, onAgain: onAgain, links: links, onWeek: onWeek)
    }

    /// Moves by whole months, never past the first or last. The month next
    /// door slides in, as a swipe would; Today, further off, jumps.
    private func move(_ by: Int) {
        let months = self.months
        guard let shown = months.firstIndex(of: page ?? HistoryMonths.start(of: .now)) else { return }
        let target = min(max(shown + by, 0), months.count - 1)
        guard target != shown, months.indices.contains(target) else { return }
        if abs(target - shown) == 1 {
            Motion.animate(.scroll) { page = months[target] }
        } else {
            page = months[target]
        }
    }
}
