import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One exercise across time. On top, the latest estimated 1RM drawn as a
/// loaded bar with the next milestone; then the climb toward it, weight and
/// reps per session, rep maxes and every session's sets. Opened from a day
/// in History, that day's sets lead and its session is marked.
/// The figures load off the main thread; the screen draws at once.
public struct ExerciseScreen: View {
    /// A link to this screen from a list: `NavigationLink(value: ExerciseScreen.Route(id))`.
    public struct Route: Hashable, Sendable {
        public let exerciseID: String
        /// The local day it was opened from, "2026-12-11".
        public let day: String?
        public init(_ exerciseID: String, day: String? = nil) {
            self.exerciseID = exerciseID
            self.day = day
        }
    }

    let exerciseID: String
    let day: String?

    @Environment(\.modelContext) private var context
    @State private var history: ExerciseHistory?
    /// Worked out once when the history loads, not on every render.
    @State var maxes: [ExerciseHistory.RepMax] = []
    @State var period: Period = .sixMonths

    public init(exerciseID: String, day: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                header
                if let history {
                    if history.sessions.isEmpty {
                        ContentUnavailableView(
                            "Not logged yet", systemImage: "chart.xyaxis.line",
                            description: Text("Log this exercise once and its chart starts here."))
                    } else {
                        let steps = history.steps(since: period.start())
                        ExerciseDayCard(sessions: Array(history.sessions.filter { isOnDay($0) }.reversed()))
                        ProgressHero(history: history, steps: steps, loading: loading)
                        if steps.count > 1 { stats(steps, history: history) }
                        climb(history, steps: steps)
                        weightAndReps(history.work(since: period.start()))
                        if !maxes.isEmpty { repMaxSection }
                        sessions(history)
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: exerciseID) {
            let loaded = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
            maxes = loaded.repMaxes()
            history = loaded
        }
    }

    var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }
    var loading: LoadingType { exercise?.traits.loadingType ?? .barbell }

    private var header: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(exerciseID)).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: subtitle).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.top, Space.s2)
        .accessibilityElement(children: .combine)
    }

    /// "Chest · Barbell · 52 sessions".
    private var subtitle: String {
        let count = history?.sessions.count
        let sessions = count.map { "\($0) session\($0 == 1 ? "" : "s")" }
        return [exercise?.detail, sessions].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    func isOnDay(_ session: ExerciseHistory.Session) -> Bool {
        day != nil && LocalDate.string(for: session.date) == day
    }

}
