import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab. Calendar first: days trained this week, month and year
/// over the month; tap a day for what you lifted, then a lift for its page.
/// Lifts second: every lift you've done with its est. 1RM and how it moved,
/// each opening the lift's page.
public struct HistoryScreen: View {
    enum Mode: Hashable {
        case calendar, lifts
    }

    @State private var mode: Mode = .calendar
    @State private var month = Date.now
    /// The edge the next month pushes in from: trailing going forward.
    @State private var edge: Edge = .trailing
    @State private var search = ""
    /// The latest finished workout, to tell a new lifter from a month off.
    @Query private var latest: [Workout]
    private let calendar = Calendar.current
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void

    public init(onAgain: @escaping (Workout) -> Void = { _ in }) {
        self.onAgain = onAgain
        // Debug builds launched with `-TopsetScreen history-lifts` open on the Lifts list.
        _mode = State(initialValue: ScreenTour.page(in: "history") == "lifts" ? .lifts : .calendar)
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        _latest = Query(newest)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Picker("Show", selection: $mode) {
                        Text("Calendar").tag(Mode.calendar)
                        Text("Lifts").tag(Mode.lifts)
                    }
                    .pickerStyle(.segmented)
                    switch mode {
                    case .calendar:
                        VStack(alignment: .leading, spacing: Space.s2) {
                            SectionLabel("Days trained")
                            CountsCard()
                        }
                        // One month at a time; the old one leaves as the new one pushes in.
                        ZStack(alignment: .top) {
                            MonthView(month: month, isNew: latest.isEmpty, onMove: move, onAgain: onAgain)
                                .id(calendar.dateInterval(of: .month, for: month)?.start)
                                .motionTransition(.push(edge))
                        }
                        .clipped()
                    case .lifts:
                        LiftsList(search: search)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("History")
            .modifier(LiftSearch(isOn: mode == .lifts && !latest.isEmpty, text: $search))
            .navigationDestination(for: ExerciseScreen.Route.self) { route in
                ExerciseScreen(exerciseID: route.exerciseID, day: route.day)
            }
        }
    }

    /// Moves by whole months, never past this one.
    private func move(_ months: Int) {
        guard months != 0, let next = calendar.date(byAdding: .month, value: months, to: month),
            calendar.compare(next, to: .now, toGranularity: .month) != .orderedDescending
        else { return }
        let from: Edge = months > 0 ? .trailing : .leading
        guard from != edge else {
            Motion.animate(.layout) { month = next }
            return
        }
        // The month on screen leaves by the transition it last drew with, so
        // a change of direction reaches it one frame before the move.
        edge = from
        Task { @MainActor in Motion.animate(.layout) { month = next } }
    }
}

/// The search field for the Lifts list, only while the list shows. It sits at
/// the bottom, under the thumb, as in iOS 26's own apps.
private struct LiftSearch: ViewModifier {
    let isOn: Bool
    @Binding var text: String

    func body(content: Content) -> some View {
        if isOn {
            content
                .searchable(text: $text, prompt: "Search your lifts")
                .toolbar { DefaultToolbarItem(kind: .search, placement: .bottomBar) }
        } else {
            content
        }
    }
}

#Preview {
    HistoryScreen()
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
