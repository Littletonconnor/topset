import Charts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One exercise across time: the latest estimated one-rep max, a chart of
/// e1RM, top set or tonnage you can scrub, rep maxes, and every session.
/// The figures load off the main thread; the screen draws at once.
public struct ExerciseScreen: View {
    /// A link to this screen from a list: `NavigationLink(value: ExerciseScreen.Route(id))`.
    public struct Route: Hashable, Sendable {
        public let exerciseID: String
        public init(_ exerciseID: String) { self.exerciseID = exerciseID }
    }

    private let exerciseID: String

    @Environment(\.modelContext) private var context
    @State private var history: ExerciseHistory?
    @State private var metric: ExerciseHistory.Metric = .e1rm
    @State private var period: Period = .sixMonths
    @State private var selected: Date?

    public init(exerciseID: String) {
        self.exerciseID = exerciseID
    }

    /// How far back the chart looks.
    enum Period: String, CaseIterable, Identifiable {
        case threeMonths = "3M"
        case sixMonths = "6M"
        case year = "1Y"
        var id: String { rawValue }

        var months: Int {
            switch self {
            case .threeMonths: 3
            case .sixMonths: 6
            case .year: 12
            }
        }

        func start(from now: Date = .now) -> Date {
            Calendar.current.date(byAdding: .month, value: -months, to: now) ?? now
        }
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
                        headline(history)
                        chart(history)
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
                        Text("PR")
                            .font(.topsetLabel)
                            .foregroundStyle(Palette.onAccent)
                            .padding(.horizontal, Space.s2).padding(.vertical, 2)
                            .background(Palette.accent, in: .capsule)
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

    private func chart(_ history: ExerciseHistory) -> some View {
        let points = history.points(metric, since: period.start())
        let picked = selected.flatMap { date in
            points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
        }
        return VStack(alignment: .leading, spacing: Space.s3) {
            Picker("Chart", selection: $metric) {
                Text("Est. 1RM").tag(ExerciseHistory.Metric.e1rm)
                Text("Top set").tag(ExerciseHistory.Metric.topSet)
                Text("Tonnage").tag(ExerciseHistory.Metric.tonnage)
            }
            .pickerStyle(.segmented)
            Chart {
                ForEach(points) { point in
                    LineMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                        .foregroundStyle(Palette.accentText)
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("Date", point.date), y: .value(axisLabel, point.value))
                        .foregroundStyle(Palette.accentText)
                        .symbolSize(points.count > 30 ? 0 : 24)
                }
                if let picked {
                    RuleMark(x: .value("Date", picked.date))
                        .foregroundStyle(Palette.ink3)
                        .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                            VStack(spacing: 0) {
                                Text(verbatim: "\(poundsText(picked.value.rounded())) lb")
                                    .font(.topsetFootnote.weight(.bold)).monospacedDigit()
                                Text(verbatim: picked.date.formatted(.dateTime.day().month(.abbreviated)))
                                    .font(.caption2)
                            }
                            .foregroundStyle(Palette.ink)
                            .padding(.horizontal, Space.s2).padding(.vertical, Space.s1)
                            .background(Palette.surface2, in: .rect(cornerRadius: Radius.sm))
                        }
                }
            }
            .chartXSelection(value: $selected)
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 200)
            .overlay {
                if points.count < 2 {
                    Text("Two sessions in this window draw a line.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .sensoryFeedback(.selection, trigger: picked?.date)
            Picker("Period", selection: $period) {
                ForEach(Period.allCases) { Text(verbatim: $0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
    }

    private var axisLabel: String {
        switch metric {
        case .e1rm: "Est. 1RM"
        case .topSet: "Top set"
        case .tonnage: "Tonnage"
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
                        value: poundsText(best.loadLb), unit: "lb")
                }
            }
        }
    }

    private func sessions(_ history: ExerciseHistory) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Sessions")
            VStack(spacing: 0) {
                ForEach(history.sessions.prefix(30)) { session in
                    HStack(spacing: Space.s3) {
                        Text(verbatim: session.date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .frame(width: 56, alignment: .leading)
                        Text(verbatim: session.text).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        if let e1rm = session.e1rmLb {
                            Text(verbatim: poundsText(e1rm))
                                .font(.topsetFootnote.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink2)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s3)
                    .accessibilityElement(children: .combine)
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        }
    }
}
