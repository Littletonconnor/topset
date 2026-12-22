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
    /// Steps counted on a walk or a treadmill; nil leaves them out.
    let steps: Int?
    let review: RunReview?
    /// A treadmill's distance from steps: the display's own figure replaces it.
    let onFix: ((Double) -> Void)?
    let onDone: () -> Void
    private let unit = RunUnit(.current)

    public init(
        entry: RunEntry, steps: Int? = nil, review: RunReview?, onFix: ((Double) -> Void)? = nil,
        onDone: @escaping () -> Void
    ) {
        self.entry = entry
        self.steps = steps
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
                RunSummaryFigures(entry: entry, steps: steps, words: words, onFix: onFix)
                if let review {
                    let highlights = words.highlights(review)
                    if !highlights.isEmpty { RunHighlightsCard(highlights: highlights) }
                    if !review.changes.isEmpty { RunChangesCard(changes: review.changes, words: words) }
                }
                if let splits = entry.detail?.splits, !splits.isEmpty {
                    RunSplitBars(splits: splits, words: words)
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

    private var words: RunSummaryWords {
        RunSummaryWords(exerciseID: entry.exerciseID, unit: unit)
    }
}

/// What was special about it, a row each: a record with the gold star, or the
/// longest in a while with a green arrow.
struct RunHighlightsCard: View {
    let highlights: [RunSummaryWords.Highlight]

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                ForEach(highlights) { highlight in
                    HStack(spacing: Space.s3) {
                        Image(systemName: highlight.isRecord ? "star.fill" : "arrow.up")
                            .font(.topsetHeadline)
                            .foregroundStyle(highlight.isRecord ? Palette.record : Palette.statusUp)
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: highlight.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            if let detail = highlight.detail {
                                Text(verbatim: detail).font(.topsetFootnote).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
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

/// Each split as a bar, the fastest whole one in gold.
struct RunSplitBars: View {
    let splits: [RunDetailRecord.Split]
    let words: RunSummaryWords

    var body: some View {
        let whole = splits.filter { $0.meters >= words.unit.metres * 0.99 }
        let fastest = whole.min { $0.seconds < $1.seconds }
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack {
                    Text("Splits").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Spacer()
                    if fastest != nil {
                        Text("Fastest in gold").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                ForEach(Array(splits.enumerated()), id: \.offset) { index, split in
                    HStack(spacing: Space.s3) {
                        Text(verbatim: words.splitLabel(index, split)).font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2).frame(minWidth: 28, alignment: .leading)
                        Capsule().fill(Palette.track).frame(height: 8)
                            .overlay(alignment: .leading) {
                                GeometryReader { proxy in
                                    Capsule()
                                        .fill(split == fastest ? Palette.record : Palette.accent)
                                        .frame(width: proxy.size.width * barShare(split, fastest: fastest))
                                }
                            }
                        Text(verbatim: timeText(Double(split.seconds))).font(.topsetBody).monospacedDigit()
                            .foregroundStyle(Palette.ink).frame(minWidth: 52, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// The fastest whole split fills the bar and slower ones draw shorter; a
    /// short last split draws by how much of a mile it covered.
    private func barShare(_ split: RunDetailRecord.Split, fastest: RunDetailRecord.Split?) -> Double {
        guard split.meters >= words.unit.metres * 0.99, split.seconds > 0, let fastest else {
            return min(1, split.meters / words.unit.metres)
        }
        return Double(fastest.seconds) / Double(split.seconds)
    }
}
