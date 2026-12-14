import Contracts
import DesignSystem
import Store
import SwiftUI

/// One AI finding on Home: its kind, the sentence as the hero with Topset's
/// numbers in bold, one figure, and one full-width action row at the bottom.
/// A Question answers in place with two to four buttons. Not now, Pin, Show
/// less and Dismiss live on long-press, as on every iPhone widget.
struct InsightCard: View {
    let insight: HomeInsight
    let record: InsightRecord
    let size: WidgetSizeClass
    /// Grows with the text, as the widget tiles do.
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1
    let onOpen: () -> Void
    let onAction: (InsightActionRecord) -> Void
    let onAnswer: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: 5) {
                Image(glyph: record.kind.systemImage)
                Text(record.kind.title)
                Spacer(minLength: Space.s2)
                Label(record.author, glyph: "sparkles").labelStyle(.titleAndIcon).foregroundStyle(Palette.ink2)
                    .lineLimit(1)
            }
            .font(.topsetLabel)
            .foregroundStyle(record.kind.tint)
            Text(InsightHeadline.text(record.headline, figures: record.figures))
                .font(size == .large ? .topsetTitle3 : .topsetHeadline)
                .foregroundStyle(Palette.ink)
                .lineLimit(size == .large ? 4 : 3)
                .fixedSize(horizontal: false, vertical: true)
            if size == .large, let why = record.body {
                Text(why).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(4)
            }
            if size == .large, let figure = record.figures.first, figure.series.count > 1 {
                StrengthLine(points: figure.series.map(\.value)).frame(height: 56)
            }
            Spacer(minLength: 0)
            footer
        }
        .padding(Space.s4)
        .frame(
            maxWidth: .infinity, minHeight: size.height(scaled: textScale), maxHeight: size.height(scaled: textScale),
            alignment: .topLeading
        )
        .background(Palette.widgetSurface, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .contentShape(.rect(cornerRadius: Radius.xl))
        .onTapGesture(perform: onOpen)
    }

    @ViewBuilder
    private var footer: some View {
        if let question = record.question {
            AnswerRow(answers: question.answers, chosen: insight.answer ?? question.answer, onAnswer: onAnswer)
        } else if let action = record.action {
            Button {
                onAction(action)
            } label: {
                HStack {
                    Text(action.label).font(.topsetCallout.weight(.semibold))
                    Spacer()
                    if let aside = action.aside { Text(aside).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
                    Image(glyph: "chevron.right").font(.footnote.weight(.bold))
                }
                .foregroundStyle(Palette.accentText)
                .frame(minHeight: HitTarget.min)
                .padding(.horizontal, Space.s3)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
            }
            .buttonStyle(.plain)
        }
    }
}

/// A Question's answers as one segmented row; the lifter's choice stays marked.
struct AnswerRow: View {
    let answers: [String]
    let chosen: String?
    let onAnswer: (String) -> Void

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(answers, id: \.self) { answer in
                Button {
                    onAnswer(answer)
                } label: {
                    Text(answer).font(.topsetFootnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .foregroundStyle(answer == chosen ? Palette.onAccent : Palette.ink)
                        .background(
                            answer == chosen ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                }
                .buttonStyle(.plain)
                .disabled(chosen != nil)
                .accessibilityAddTraits(answer == chosen ? .isSelected : [])
            }
        }
    }
}
