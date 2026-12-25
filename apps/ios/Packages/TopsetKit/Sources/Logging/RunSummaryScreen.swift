import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// What Topset tracked, once a run, class or other cardio ends, in the live screen's order:
/// time largest, then distance, then the smaller figures in one quiet row.
/// Under it, the way it went on a map when it was outdoors, what was special about it (a record keeps a new best's gold
/// star), how it went against your last few of the same kind, and the splits.
/// Anything but a run or a walk asks how hard it was, and shows the time in each heart rate zone.
/// It is already saved.
public struct RunSummaryScreen: View {
    let entry: RunEntry
    let review: RunReview?
    let cardioReview: CardioReview?
    /// Takes the display's own distance, in place of a treadmill's from steps or where there is none.
    let onFix: ((Double) -> Void)?
    /// Keeps how hard it was; nil for a run or a walk, which asks nothing.
    let onEffort: ((CardioEffort?) -> Void)?
    let onDone: () -> Void
    /// Friends' trail, drawn by the caller; it takes no space without friends.
    private let trail: AnyView?
    private let unit = RunUnit(.current)
    /// The way it went; nil for a treadmill or a class.
    @State private var route: RouteOnMap?

    public init(
        entry: RunEntry, review: RunReview?, cardioReview: CardioReview? = nil,
        onFix: ((Double) -> Void)? = nil, onEffort: ((CardioEffort?) -> Void)? = nil, trail: AnyView? = nil,
        onDone: @escaping () -> Void
    ) {
        self.trail = trail
        self.entry = entry
        self.review = review
        self.cardioReview = cardioReview
        self.onEffort = onEffort
        self.onFix = onFix
        self.onDone = onDone
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                SceneCard(
                    entry.exerciseID, title: Text(verbatim: words.title),
                    detail: Text(
                        entry.startedAt,
                        format: .dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()),
                    light: TrailLight(at: entry.startedAt))
                figures
                if let route { RouteMapCard(lines: route.lines, region: route.region) }
                if let onEffort {
                    Card {
                        EffortChoice(selected: entry.detail?.effort) {
                            onEffort($0.flatMap(CardioEffort.init(rawValue:)))
                        }
                    }
                }
                if let trail { trail }
                if let review {
                    let highlights = words.highlights(review)
                    if !highlights.isEmpty { HighlightRows(highlights) }
                    if !review.changes.isEmpty { changes(review.changes.map(words.row)) }
                }
                if let cardioReview { changes(words.rows(cardioReview)) }
                if !zones.isEmpty { ZoneBars(zones) }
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
        .onAppear { if route == nil { route = entry.route.map(RouteOnMap.init) } }
        .cueOnAppear(review?.bests.isEmpty == false ? .newBest : .workoutDone)
    }

    /// A run's or a walk's page stays as it is: only the rest show their zones.
    private var zones: [ZoneBars.Row] {
        guard !CardioExercises.isOnFoot(entry.exerciseID) else { return [] }
        return HeartZones.bars(entry.detail?.zoneSeconds ?? []).map {
            ZoneBars.Row(zone: $0.zone, share: $0.share, time: $0.text)
        }
    }

    private func changes(_ rows: [RunSummaryWords.Row]) -> some View {
        RunChangesCard(title: words.againstUsual, rows: rows)
    }

    private var figures: some View {
        let distance = RunFigure.distance(entry.metres, exerciseID: entry.exerciseID)
        return RunFiguresCard(
            time: timeText(entry.seconds), distance: distance?.value, unit: distance?.unit ?? "",
            figures: RunFigure.all(
                .init(exerciseID: entry.exerciseID, metres: entry.metres, seconds: entry.seconds, detail: entry.detail),
                unit: unit
            )
            .map { RunCardFigure(label: $0.label, value: $0.value, unit: $0.unit, isHeart: $0.isHeart) }
        ) {
            if let onFix, let activity = CardioActivity(rawValue: entry.exerciseID) {
                DistanceFix(activity: activity, metres: entry.metres, onFix: onFix)
            }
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

/// Mile time, distance and heart rate, or a rower's 500 m time, against the last few of the same
/// kind: green when better, plain when not, never red.
struct RunChangesCard: View {
    let title: String
    let rows: [RunSummaryWords.Row]

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .padding(.bottom, Space.s1)
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().overlay(Palette.separator) }
                    HStack {
                        Text(verbatim: row.label).font(.topsetBody).foregroundStyle(Palette.ink2)
                        Spacer()
                        verdict(row.verdict)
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
