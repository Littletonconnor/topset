import Contracts
import DesignSystem
import Store
import SwiftUI

/// One finding in full: the sentence, the AI's why, each figure Topset
/// computed with its period and line, and the sessions behind a finding about
/// one lift. The action, Ask the AI that wrote it, and the lifter's controls
/// sit at the bottom.
struct InsightDetailScreen: View {
    let insight: HomeInsight
    let handlers: InsightHandlers
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let record = insight.record {
                List {
                    Section {
                        Label(record.kind.title, systemImage: record.kind.systemImage).font(.topsetLabel)
                            .foregroundStyle(record.kind.tint)
                        Text(InsightHeadline.text(record.headline, figures: record.figures)).font(.topsetTitle3)
                        if let why = record.body { Text(why).font(.topsetBody).foregroundStyle(Palette.ink2) }
                        Text("From \(record.author) · \(record.updatedAt.formatted(.relative(presentation: .named)))")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    if !record.figures.isEmpty {
                        Section("Topset’s numbers") { ForEach(record.figures, id: \.label) { FigureRow(figure: $0) } }
                    }
                    InsightSessions(record: record) { exerciseID, day in
                        dismiss()
                        handlers.openDay(exerciseID, day)
                    }
                    controls(record)
                }
                .navigationTitle(record.kind.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } } }
            }
        }
    }

    private func controls(_ record: InsightRecord) -> some View {
        Section {
            if let question = record.question {
                AnswerRow(answers: question.answers, chosen: insight.answer ?? question.answer) {
                    handlers.answer(insight, $0)
                }
            } else if let action = record.action {
                Button(action.label) {
                    dismiss()
                    handlers.act(insight, action)
                }
            }
            if handlers.canAsk(insight) {
                Button("Ask \(record.author)", systemImage: "sparkles") { handlers.ask(insight) }
            }
            Button(insight.pinned ? "Unpin from Today" : "Pin to Today") { handlers.pin(insight, !insight.pinned) }
            Button("Show less like this") {
                handlers.showLess(insight)
                dismiss()
            }
            Button("Dismiss", role: .destructive) {
                handlers.dismiss(insight)
                dismiss()
            }
        } footer: {
            Text(
                "Dismiss stops findings about this topic from every AI for 28 days. You can allow them again in Your AI on Today."
            )
        }
    }
}

/// One figure: what it is, the number and its change, and the line behind it.
struct FigureRow: View {
    let figure: InsightFigureRecord

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(figure.label).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: figure.display).numberStyle(.md)
                if let change = figure.changeDisplay {
                    Text(verbatim: change).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                Spacer()
                Text(figure.period.label).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if let detail = figure.detail { Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            if figure.series.count > 1 { StrengthLine(points: figure.series.map(\.value)).frame(height: 64) }
        }
    }
}
