import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// What Topset tracked, once the run or walk ends, in the live screen's order:
/// time largest, then distance, then the smaller figures in one quiet row.
/// Under it, what was special about it (a record keeps a new best's gold
/// star), how it went against your last few of the same kind, and the splits.
/// It is already saved.
public struct RunSummaryScreen: View {
    let entry: RunEntry
    let review: RunReview?
    /// A treadmill's distance from steps: the display's own figure replaces it.
    let onFix: ((Double) -> Void)?
    let onDone: () -> Void
    /// Friends' trail, drawn by the caller; it takes no space without friends.
    private let trail: AnyView?
    private let unit = RunUnit(.current)

    public init(
        entry: RunEntry, review: RunReview?, onFix: ((Double) -> Void)? = nil, trail: AnyView? = nil,
        onDone: @escaping () -> Void
    ) {
        self.trail = trail
        self.entry = entry
        self.review = review
        self.onFix = onFix
        self.onDone = onDone
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: words.title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        verbatim: entry.startedAt.formatted(
                            .dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
                    )
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                figures
                if let trail { trail }
                if let review {
                    let highlights = words.highlights(review)
                    if !highlights.isEmpty { HighlightRows(highlights) }
                    if !review.changes.isEmpty { RunChangesCard(changes: review.changes, words: words) }
                }
                if let splits = entry.detail?.splits, !splits.isEmpty {
                    SplitBars(rows(splits))
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Done", action: onDone)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .cueOnAppear(review?.bests.isEmpty == false ? .newBest : .workoutDone)
    }

    private var figures: some View {
        RunFiguresCard(
            time: timeText(entry.seconds),
            distance: String(format: "%.2f", DistanceUnit.long.value(ofMetres: entry.metres)), unit: words.unitText,
            figures: RunFigure.all(metres: entry.metres, seconds: entry.seconds, detail: entry.detail, unit: unit)
                .map { RunCardFigure(label: $0.label, value: $0.value, unit: $0.unit, isHeart: $0.isHeart) }
        ) {
            if let onFix { TreadmillFix(metres: entry.metres, onFix: onFix) }
        }
    }

    /// Whether this one set a new fastest mile or km.
    private var setFastestSplit: Bool {
        review?.bests.contains { if case .fastestSplit = $0 { true } else { false } } ?? false
    }

    private func rows(_ splits: [RunDetailRecord.Split]) -> [SplitBars.Row] {
        let bars = RunSplitBar.bars(
            splits.map { RunSplit(metres: $0.meters, seconds: Double($0.seconds)) }, unit: unit)
        return zip(splits, bars).enumerated().map { index, split in
            SplitBars.Row(
                label: words.splitLabel(index, split.0), share: split.1.share,
                isBest: split.1.isFastest && setFastestSplit,
                time: timeText(Double(split.0.seconds)))
        }
    }

    private var words: RunSummaryWords {
        RunSummaryWords(exerciseID: entry.exerciseID, unit: unit)
    }
}

/// Mile time, distance and heart rate against the last few runs of the same
/// kind: green when better, plain when not, never red.
struct RunChangesCard: View {
    let changes: [RunReview.Change]
    let words: RunSummaryWords

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                Text(words.againstUsual).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .padding(.bottom, Space.s1)
                ForEach(Array(changes.enumerated()), id: \.offset) { index, change in
                    if index > 0 { Divider().overlay(Palette.separator) }
                    HStack {
                        Text(verbatim: words.changeLabel(change.kind)).font(.topsetBody).foregroundStyle(Palette.ink2)
                        Spacer()
                        verdict(words.verdict(change))
                    }
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func verdict(_ verdict: RunSummaryWords.Verdict) -> some View {
        HStack(spacing: Space.s1) {
            if let symbol = verdict.symbol { Image(systemName: symbol).accessibilityHidden(true) }
            Text(verbatim: verdict.text).monospacedDigit()
        }
        .font(.topsetCallout.weight(.semibold))
        .foregroundStyle(verdict.better ? Palette.statusUp : verdict.symbol == nil ? Palette.ink2 : Palette.ink)
    }
}
