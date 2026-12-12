import Charts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One exercise across time: the latest estimated one-rep max, a chart of
/// e1RM or top set you can scrub, rep maxes, and every session. Opened from
/// a day in History, that day's sets lead and its session is marked.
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

    private let exerciseID: String
    private let day: String?

    @Environment(\.modelContext) private var context
    @State private var history: ExerciseHistory?
    @State private var metric: ExerciseHistory.Metric = .e1rm
    @State private var period: Period = .sixMonths

    public init(exerciseID: String, day: String? = nil) {
        self.exerciseID = exerciseID
        self.day = day
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                if let history {
                    if history.sessions.isEmpty {
                        ContentUnavailableView(
                            "Not logged yet", systemImage: "chart.xyaxis.line",
                            description: Text("Log this exercise once and its chart starts here."))
                    } else {
                        dayCard(history)
                        VStack(alignment: .leading, spacing: Space.s4) {
                            headline(history)
                            ExerciseChart(history: history, metric: $metric, period: $period)
                        }
                        .padding(Space.s4)
                        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
                        repMaxes(history)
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
            history = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
        }
    }

    private var exercise: CatalogExercise? { Catalog.exercise(exerciseID) }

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

    private func headline(_ history: ExerciseHistory) -> some View {
        let latest = history.latest
        let isBest = latest?.e1rmLb != nil && latest?.e1rmLb == history.bestE1RMLb && history.sessions.count > 1
        let change = history.change(.e1rm, since: period.start())
        return VStack(alignment: .leading, spacing: Space.s1) {
            if let latest {
                SectionLabel(verbatim: "Est. 1RM · \(latest.date.formatted(.dateTime.day().month(.abbreviated)))")
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Text(verbatim: latest.e1rmLb.map(poundsText) ?? "–").numberStyle(.xl).foregroundStyle(Palette.ink)
                    Text("lb").font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    if isBest {
                        Badge(verbatim: "PR", prominent: true)
                    }
                    Spacer(minLength: 0)
                    if let change {
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(verbatim: "\(change >= 0 ? "+" : "−")\(poundsText(abs(change)))")
                                .numberStyle(.sm).foregroundStyle(change >= 0 ? Palette.accentText : Palette.ink2)
                            Text(verbatim: period == .year ? "1 year" : "\(period.months) months")
                                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                }
                if let set = latest.bestSetText {
                    Text(verbatim: "from \(set)").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func isOnDay(_ session: ExerciseHistory.Session) -> Bool {
        day != nil && LocalDate.string(for: session.date) == day
    }

    /// The day History opened this from, with every set done that day.
    @ViewBuilder
    private func dayCard(_ history: ExerciseHistory) -> some View {
        let sessions = Array(history.sessions.filter { isOnDay($0) }.reversed())
        if let first = sessions.first {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(first.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                ForEach(sessions) { session in
                    SetChips(chips: DaySummary.chips(session.sets))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .background(Palette.accentText.opacity(0.12), in: .rect(cornerRadius: Radius.xl))
            .accessibilityElement(children: .combine)
        }
    }

    private func repMaxes(_ history: ExerciseHistory) -> some View {
        let maxes = history.repMaxes()
        return VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Rep maxes")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s2), count: 3), spacing: Space.s2)
            {
                ForEach(maxes) { best in
                    StatTile(
                        LocalizedStringKey(best.reps == 1 ? "1 rep" : "\(best.reps) reps"),
                        value: poundsText(best.loadLb), unit: "lb",
                        detail: best.date.formatted(.dateTime.day().month(.abbreviated)))
                }
            }
        }
    }

    private func sessions(_ history: ExerciseHistory) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Sessions")
            VStack(spacing: 0) {
                ForEach(Array(history.sessions.prefix(30).enumerated()), id: \.element.id) { index, session in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    HStack(spacing: Space.s3) {
                        Text(verbatim: session.date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .frame(width: 56, alignment: .leading)
                        Text(verbatim: session.text).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        if let e1rm = session.e1rmLb {
                            Text(verbatim: poundsText(e1rm))
                                .font(.topsetFootnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s3)
                    .background(isOnDay(session) ? Palette.accentText.opacity(0.12) : .clear)
                    .accessibilityElement(children: .combine)
                }
            }
            .background(Palette.surface1)
            .clipShape(.rect(cornerRadius: Radius.lg))
        }
    }
}
