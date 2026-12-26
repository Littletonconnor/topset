import Charts
import Contracts
import DesignSystem
import Store
import SwiftUI

/// One finding in full, opened from its row in Your progress: who wrote it and
/// when, the sentence, the AI's why, the chart Topset drew behind it, Topset's
/// numbers, and the workouts behind a finding about one lift. The action and
/// Ask the AI sit at the bottom; Pin, Show less and Clear live behind ⋯.
struct InsightDetailScreen: View {
    let insight: HomeInsight
    let handlers: InsightHandlers
    var now: Date = .now
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let record = insight.record {
                List {
                    hero(record)
                    if let figure = InsightChartFigure.pick(record.figures) {
                        Section { FindingChart(figure: figure) }
                    }
                    if !record.figures.isEmpty {
                        Section("Topset’s numbers") { ForEach(record.figures, id: \.label) { FigureRow(figure: $0) } }
                    }
                    InsightSessions(record: record) { exerciseID, day in
                        dismiss()
                        handlers.openDay(exerciseID, day)
                    }
                    actions(record)
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                    ToolbarItem(placement: .primaryAction) { MoreMenu { menu } }
                }
            }
        }
    }

    private func hero(_ record: InsightRecord) -> some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s2) {
                FindingByline(author: record.author, date: record.updatedAt, now: now)
                SceneCard(
                    InsightSessions.exerciseID(record) ?? "barbell-row", title: Text(verbatim: record.headline),
                    light: TrailLight(at: now))
                if let why = record.body {
                    Text(why).font(.topsetBody).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: Space.s1, bottom: 0, trailing: Space.s1))
        }
    }

    /// The finding's one action, as the screen's one blue button, then Ask.
    private func actions(_ record: InsightRecord) -> some View {
        Section {
            VStack(spacing: Space.s3) {
                if let question = record.question {
                    AnswerRow(answers: question.answers, chosen: insight.answer ?? question.answer) {
                        handlers.answer(insight, $0)
                    }
                } else if let action = InsightButtons.ownAction(record) {
                    PrimaryButton(action.label, detail: nil) {
                        dismiss()
                        handlers.act(insight, action)
                    }
                }
                if InsightButtons.showsAsk(record, canAsk: handlers.canAsk(insight)) {
                    TintedButton(
                        "Ask \(record.author)", systemImage: "sparkles", tint: Palette.dataSleep
                    ) {
                        // An ask that is the finding's own action counts as acting on it.
                        if let action = InsightButtons.askAction(record) {
                            dismiss()
                            handlers.act(insight, action)
                        } else {
                            handlers.ask(insight)
                        }
                    }
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Not now", systemImage: "clock") {
            handlers.notNow(insight)
            dismiss()
        }
        Button(insight.pinned ? "Unpin" : "Pin to Today", systemImage: insight.pinned ? "pin.slash" : "pin") {
            handlers.pin(insight, !insight.pinned)
        }
        Button("Show less like this", systemImage: "hand.thumbsdown") {
            handlers.showLess(insight)
            dismiss()
        }
        Button("Clear", systemImage: "xmark.circle", role: .destructive) {
            dismiss()
            handlers.dismiss(insight)
        }
    }
}

/// The buttons under a finding: its own action, then Ask the AI that wrote
/// it. An action that only asks the AI is the Ask button, so it shows once.
enum InsightButtons {
    static let askKind = "ask_ai"

    /// The finding's action as the blue button, unless it is an ask.
    static func ownAction(_ record: InsightRecord) -> InsightActionRecord? {
        guard let action = record.action, action.kind != askKind else { return nil }
        return action
    }

    /// The finding's action when it is an ask, for the Ask button to run, so
    /// the tap counts as acting on the finding.
    static func askAction(_ record: InsightRecord) -> InsightActionRecord? {
        guard let action = record.action, action.kind == askKind else { return nil }
        return action
    }

    /// Ask shows when the AI can take a prompt, or when asking is the
    /// finding's action (with no AI to open, it offers to connect one).
    static func showsAsk(_ record: InsightRecord, canAsk: Bool) -> Bool {
        canAsk || record.action?.kind == askKind
    }
}

/// Which figure the finding's chart draws: the first with a line behind it.
enum InsightChartFigure {
    static func pick(_ figures: [InsightFigureRecord]) -> InsightFigureRecord? {
        figures.first { $0.series.count > 1 }
    }
}

/// The chart behind a finding: a stack of plates for each count, or a line,
/// with what it is above and the period it covers.
struct FindingChart: View {
    let figure: InsightFigureRecord
    private let values: [Double]
    /// "Nov 2" for the first stack, built once here rather than on every render.
    private let first: String

    init(figure: InsightFigureRecord) {
        self.figure = figure
        values = figure.series.map(\.value)
        first = Self.day(figure.series.first)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SideBySide {
                Text(figure.label).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
            } trailing: {
                Text(figure.period.label).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if FindingCard.counted.contains(figure.metric) {
                CountStacks(values, first: first)
                    .clipShape(.rect(cornerRadius: Radius.md))
            } else {
                StrengthLine(points: values, tint: StrengthLine.tint(figure.metric)).frame(
                    height: 110)
            }
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private static func day(_ point: InsightFigureRecord.Point?) -> String {
        point.flatMap { LocalDate.date(from: $0.date) }?.formatted(.dateTime.month(.abbreviated).day()) ?? ""
    }
}

/// One figure: what it is on the left, the number and its change on the right.
struct FigureRow: View {
    let figure: InsightFigureRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SideBySide(alignment: .firstTextBaseline) {
                Text(figure.label).font(.topsetBody).foregroundStyle(Palette.ink)
            } trailing: {
                Text(verbatim: [figure.display, figure.changeDisplay].compactMap(\.self).joined(separator: " · "))
                    .font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            if let detail = figure.detail { Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
        }
        .accessibilityElement(children: .combine)
    }
}
