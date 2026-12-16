import Charts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A quick look back at one lift without leaving the workout, from its
/// History pill: the same chart card as the lift's page, small (est. 1RM
/// over six months and how it moved), and your last two sessions, so you
/// check and get back to lifting. See full history opens the lift's whole
/// page in the same sheet, grown to full height.
struct LiftHistorySheet: View {
    let exercise: WorkoutExercise
    let links: WorkoutLinks

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var sessions: [PastSession]?
    /// Est. max per session over six months, oldest first.
    @State private var points: [ExerciseHistory.Point] = []
    @State private var detent = PresentationDetent.medium
    @State private var showsAll = false

    var body: some View {
        NavigationStack {
            Group {
                if let sessions, sessions.isEmpty {
                    ContentUnavailableView {
                        Label("No history yet", systemImage: "clock.arrow.circlepath")
                    } description: {
                        Text("After today, every session of \(exercise.name) shows here.")
                    }
                } else {
                    peek
                }
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: exercise.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .navigationDestination(isPresented: $showsAll) {
                links.content(.exerciseHistory(exerciseID: exercise.exerciseID)) { _ in }
            }
        }
        .presentationDetents([.medium, .large], selection: $detent)
        .task(id: exercise.id) {
            let history = await ExerciseHistoryQuery.load(exercise.exerciseID, from: context.container)
            let start = Calendar.current.date(byAdding: .month, value: -6, to: .now) ?? .distantPast
            points = history.points(.e1rm, since: start)
            sessions = PastSession.recent(from: history, before: exercise.workout?.startedAt ?? .now, limit: 2)
        }
    }

    private var peek: some View {
        List {
            if let last = points.last {
                Section {
                    chartCard(last)
                        .listRowBackground(Palette.surface1)
                }
            }
            Section {
                ForEach(sessions ?? []) { session in
                    PastSessionRow(session: session)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Palette.surface1)
                }
            } header: {
                SectionLabel("Last sessions")
            }
            Section {
                Button {
                    detent = .large
                    showsAll = true
                } label: {
                    Label("See full history", systemImage: "chart.line.uptrend.xyaxis")
                        .foregroundStyle(Palette.accentText)
                }
                .listRowBackground(Palette.surface1)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    /// "EST. 1RM · 6 MONTHS", the latest estimate, how far it moved, and the line.
    private func chartCard(_ last: ExerciseHistory.Point) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionLabel("Est. max · 6 months")
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: loadText(last.value, whole: true))
                    .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                Text(verbatim: WeightUnit.current.symbol)
                    .font(.system(.headline, design: .rounded, weight: .semibold)).foregroundStyle(Palette.ink3)
            }
            if let first = points.first, points.count > 1 {
                let change = WeightUnit.current.fromPounds(last.value - first.value).rounded()
                HStack(spacing: Space.s1) {
                    if change > 0 { Image(systemName: "arrow.up").font(.caption.weight(.bold)) }
                    Text(
                        verbatim: change == 0
                            ? "Level"
                            : "\(decimalText(abs(change))) \(WeightUnit.current.symbol)\(change < 0 ? " lower" : "")")
                    Text(verbatim: "since \(first.date.formatted(.dateTime.month(.abbreviated).day()))")
                        .foregroundStyle(Palette.ink2)
                }
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(change > 0 ? Palette.statusUp : Palette.ink2)
            }
            if points.count >= 3 {
                Chart(points) { point in
                    LineMark(
                        x: .value("Date", point.date), y: .value("Est. max", WeightUnit.current.fromPounds(point.value))
                    )
                    .foregroundStyle(Palette.statusUp)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 64)
                .padding(.top, Space.s2)
                .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
