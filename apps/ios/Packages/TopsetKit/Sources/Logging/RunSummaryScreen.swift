import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// What Topset tracked, once the run or walk ends, and how it compares. It is
/// already saved. A record gets the gold band a lift's new best gets; then the
/// distance, how this one went against your last few of the same kind (green
/// when better, plain when not, never red), and the splits with the fastest in gold.
public struct RunSummaryScreen: View {
    let entry: RunEntry
    let review: RunReview?
    /// A treadmill's distance from steps: the display's own figure replaces it.
    let onFix: ((Double) -> Void)?
    let onDone: () -> Void
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    public init(
        entry: RunEntry, review: RunReview?, onFix: ((Double) -> Void)? = nil, onDone: @escaping () -> Void
    ) {
        self.entry = entry
        self.review = review
        self.onFix = onFix
        self.onDone = onDone
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: words.title).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        verbatim: entry.startedAt.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
                    )
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                if let review, !review.bests.isEmpty {
                    RunBestBand(lines: review.bests.map { words.best($0) })
                }
                hero
                if let onFix { TreadmillFix(metres: entry.metres, onFix: onFix) }
                if let review, !review.changes.isEmpty {
                    RunChangesCard(changes: review.changes, words: words)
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

    private var hero: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: String(format: "%.2f", scale.value(ofMetres: entry.metres)))
                        .runFigure(lead: true).foregroundStyle(Palette.ink)
                    Text(verbatim: words.unitText).font(.topsetTitle3).foregroundStyle(Palette.ink2)
                }
                Text(verbatim: heroLine).font(.topsetBody).foregroundStyle(Palette.ink2)
                HStack(spacing: Space.s6) {
                    if let speed = RunRecords.pace(metres: entry.metres, seconds: entry.seconds, unit: unit)
                        .flatMap({ $0 > 0 ? 3600 / $0 : nil })
                    {
                        StatFigure("Avg speed", value: String(format: "%.1f", speed), unit: words.speedUnit)
                    }
                    if let bpm = entry.detail?.avgBpm {
                        StatFigure("Avg heart rate", value: "\(bpm) bpm", tint: Palette.dataHRV)
                    }
                    if let climb = entry.detail?.elevationGainM {
                        StatFigure("Climb", value: words.climb(climb))
                    }
                }
                .padding(.top, Space.s1)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// "27:52 · 8:42 /mi · Your longest run since October".
    private var heroLine: String {
        var parts = [timeText(entry.seconds)]
        if let pace = RunRecords.pace(metres: entry.metres, seconds: entry.seconds, unit: unit) {
            parts.append("\(timeText(pace)) \(words.paceUnit)")
        }
        if let since = review?.longestSince { parts.append(words.longestSince(since)) }
        return parts.joined(separator: " · ")
    }
}

/// A record the run set, in the gold of a lift's new best.
struct RunBestBand: View {
    let lines: (title: String, detail: String)

    init(lines: [(title: String, detail: String)]) {
        let first = lines.first ?? (title: "", detail: "")
        let more = lines.dropFirst().map(\.title).joined(separator: ", ")
        self.lines = (first.title, more.isEmpty ? first.detail : "\(first.detail) · \(more)")
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            StackBars(size: 24, tint: Palette.record)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: lines.title).font(.topsetHeadline).foregroundStyle(Palette.record)
                Text(verbatim: lines.detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s3)
        .background(Palette.record.opacity(0.14), in: .rect(cornerRadius: Radius.md))
        .accessibilityElement(children: .combine)
    }
}

/// Mile time, distance and heart rate against the last few runs of the same kind.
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
                        Label(words.changeText(change), systemImage: change.better ? "arrow.up" : "arrow.down")
                            .font(.topsetCallout)
                            .foregroundStyle(change.better ? Palette.statusUp : Palette.ink2)
                            .labelStyle(.titleAndIcon)
                            .opacity(change.change == 0 ? 0.6 : 1)
                    }
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
                }
            }
        }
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
