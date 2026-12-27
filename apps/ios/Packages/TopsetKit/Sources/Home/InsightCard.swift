import Contracts
import DesignSystem
import Store
import SwiftUI

/// One AI finding on Home, laid out like the canvas: the kind and its author
/// on one line, the sentence as the hero with Topset's numbers in the kind's
/// colour, the evidence as chips, and one action as a full-width row under a
/// hairline. A Question answers in place with two to four buttons. Not now,
/// Pin, Show less and Dismiss live on long-press and behind a swipe.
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
        VStack(alignment: .leading, spacing: 0) {
            header
            Text(InsightHeadline.text(record.headline, figures: record.figures, tint: record.kind.tint))
                .font(size == .large ? .topsetTitle3 : .topsetHeadline)
                .foregroundStyle(Palette.ink)
                .maxLines(size == .large ? 4 : 3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s2)
            if size == .large, let why = record.body {
                Text(why).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(4)
                    .padding(.top, Space.s1)
            }
            if size == .large, let figure = record.figures.first, figure.series.count > 1 {
                StrengthLine(points: figure.series.map(\.value), tint: StrengthLine.tint(figure.metric)).frame(
                    height: 56
                ).padding(.top, Space.s3)
            }
            if !chips.isEmpty {
                InsightChips(figures: chips).padding(.top, Space.s3)
            }
            Spacer(minLength: Space.s3)
            footer
        }
        .padding([.top, .horizontal], Space.s4)
        .frame(maxWidth: .infinity, minHeight: size.height(scaled: textScale), alignment: .topLeading)
        .cardSurface()
        .contentShape(.rect(cornerRadius: Radius.xl))
        .onTapGesture(perform: onOpen)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: record.kind.systemImage)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: 18, height: 18).inFixedShape()
                .background(record.kind.tint, in: .rect(cornerRadius: 5, style: .continuous))
                .accessibilityHidden(true)
            Text(record.kind.title).foregroundStyle(record.kind.tint)
            Text(verbatim: "· \(record.author)").foregroundStyle(Palette.ink2).maxLines(1)
            Spacer(minLength: 0)
        }
        .font(.topsetFootnote.weight(.semibold))
    }

    /// Two figures fit a medium card, three a large one.
    private var chips: [InsightFigureRecord] {
        Array(record.figures.prefix(size == .large ? 3 : 2))
    }

    @ViewBuilder
    private var footer: some View {
        if let question = record.question {
            AnswerRow(answers: question.answers, chosen: insight.answer ?? question.answer, onAnswer: onAnswer)
                .padding(.bottom, Space.s4)
        } else if let action = record.action {
            VStack(spacing: 0) {
                Rectangle().fill(Palette.separator).frame(height: 0.5).padding(.horizontal, -Space.s4)
                Button {
                    onAction(action)
                } label: {
                    HStack(spacing: Space.s2) {
                        Text(action.label).font(.topsetCallout.weight(.semibold)).foregroundStyle(.tint)
                        Spacer(minLength: Space.s2)
                        if let aside = action.aside {
                            Text(aside).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(1)
                        }
                        Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Palette.ink3)
                    }
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        } else {
            Color.clear.frame(height: Space.s1)
        }
    }
}

/// The evidence behind a finding, as Topset computed it: a small label over
/// the number, one chip per figure.
struct InsightChips: View {
    let figures: [InsightFigureRecord]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2))
            : AnyLayout(HStackLayout(spacing: Space.s2))
        layout {
            ForEach(figures, id: \.self) { figure in
                VStack(alignment: .leading, spacing: 1) {
                    Text(figure.label).font(.caption2.weight(.medium)).foregroundStyle(Palette.ink2)
                    Text(figure.display).font(.topsetCallout.weight(.bold)).fontDesign(.rounded)
                        .monospacedDigit().foregroundStyle(Palette.ink)
                }
                .maxLines(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, Space.s3 - 2)
                .padding(.vertical, 6)
                .background(Palette.track, in: .rect(cornerRadius: Radius.sm, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A Question's answers as one segmented row; the lifter's choice stays marked.
struct AnswerRow: View {
    let answers: [String]
    let chosen: String?
    let onAnswer: (String) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s1)) : AnyLayout(HStackLayout(spacing: Space.s1))
        layout {
            ForEach(answers, id: \.self) { answer in
                Button {
                    onAnswer(answer)
                } label: {
                    Text(answer).font(.topsetFootnote.weight(.semibold)).maxLines(1).minimumScaleFactor(0.8)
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
