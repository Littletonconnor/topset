import Contracts
import DesignSystem
import SwiftUI

/// What did I beat? The newest record: the lift, the set, and when, gold for
/// the 24 hours after it. A tap opens that lift.
struct RecordsWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: WidgetType.records.title, systemImage: WidgetType.records.systemImage, tint: Palette.record,
            size: size, verdict: verdict, event: isFresh, opens: data.latestRecord != nil
        ) {
            if let record = data.latestRecord {
                // The lift leads: "215 × 8 @ 7" means nothing until you know what was lifted.
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: record.name).font(.topsetHeadline).lineLimit(2)
                        .foregroundStyle(isFresh ? Palette.onRecord : Palette.ink)
                    WidgetNumber(value: size == .small ? Self.loadAndReps(record.setText) : record.setText)
                }
            } else {
                EmptyWidgetBody(sentence: "Beat a past best and it shows here.", outline: false)
            }
        }
    }

    /// "65 × 11 @ 8" and "65 × 11, 2 left" as "65 × 11".
    static func loadAndReps(_ setText: String) -> String {
        setText.components(separatedBy: " @ ")[0].components(separatedBy: ", ")[0]
    }

    private var isFresh: Bool {
        data.latestRecord.map { data.now.timeIntervalSince($0.date) < 86_400 } ?? false
    }

    /// "New best" the first day; after that what the set is and when: "Strongest set yet · Dec 14".
    var verdict: Verdict? {
        guard let record = data.latestRecord else { return nil }
        if isFresh { return .up(String(localized: "New best")) }
        return .neutral(String(localized: "Strongest set yet · \(record.dayText)"))
    }
}

/// Is each muscle getting enough? Each muscle's hard sets this week, or last
/// week's until this one has a workout, against
/// the low end of its weekly range, one row a muscle, the furthest behind
/// first; the large size lists every muscle. A tap explains what counts as a
/// hard set. Never one total across muscles, never tonnage.
struct VolumeWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    @State private var explaining = false

    var body: some View {
        WidgetTile(
            label: WidgetType.volume.title, systemImage: WidgetType.volume.systemImage, tint: Palette.accentText,
            size: size, corner: data.volumeIsLastWeek ? String(localized: "Last week") : String(localized: "This week"),
            verdict: Self.verdict(
                data.volume, isDeload: data.isDeload, isLastWeek: data.volumeIsLastWeek, isStrength: data.isStrength),
            opens: true
        ) {
            if data.volume.isEmpty {
                EmptyWidgetBody(sentence: "Log a workout to see how many sets each muscle gets.", outline: false)
            } else {
                VStack(spacing: Space.s2) {
                    // Ordered once when Home loads, the furthest behind first.
                    ForEach(data.volumeBehindFirst.prefix(size == .large ? 9 : 3)) { VolumeBar(volume: $0) }
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture { explaining = true }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Explains what counts as a hard set"))
        .sheet(isPresented: $explaining) { InfoSheet(.weeklySets) }
    }

    /// What to do about the muscle furthest behind, of every muscle shown or not: "3 sets of chest to go this week".
    /// A deload week runs under every range on purpose, and says so instead.
    /// Until the week's first workout the card shows last week, and says what to
    /// add this one: 2 sets at most, the step that lets a muscle keep up.
    /// A strength program needs fewer sets, so its card says which range a muscle is under and asks for nothing.
    static func verdict(
        _ volume: [HomeData.Volume], isDeload: Bool = false, isLastWeek: Bool = false, isStrength: Bool = false
    ) -> Verdict? {
        guard !volume.isEmpty else { return nil }
        if isDeload { return .neutral(String(localized: "Deload week: fewer sets on purpose")) }
        let behind = volume.filter { $0.sets < $0.target }
        guard let most = behind.max(by: { $0.target - $0.sets < $1.target - $1.sets }) else {
            return .up(
                isLastWeek ? String(localized: "Every muscle got enough") : String(localized: "Every muscle on track"))
        }
        let short = Int((most.target - most.sets).rounded(.up))
        let muscle = most.group.lowercased()
        if isStrength {
            return .neutral(String(localized: "\(most.group) under the range for growth"))
        }
        if isLastWeek {
            return .neutral(
                short == 1
                    ? String(localized: "Add 1 set of \(muscle) this week")
                    : String(localized: "Add 2 sets of \(muscle) this week"))
        }
        return .neutral(
            short == 1
                ? String(localized: "1 set of \(muscle) to go this week")
                : String(localized: "\(short) sets of \(muscle) to go this week"))
    }
}

/// One muscle: its name, a bar that fills at the low end of its range, and
/// "7, aim for 10". Green, with the sets alone, once it is reached.
struct VolumeBar: View {
    let volume: HomeData.Volume

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .footnote) private var nameWidth: CGFloat = 84
    /// Every row's count takes the same room, so the bars line up.
    @ScaledMetric(relativeTo: .footnote) private var amountWidth: CGFloat = 92

    var body: some View {
        if typeSize.isAccessibilitySize {
            // One under another, so neither the name nor the count is cut off.
            VStack(alignment: .leading, spacing: Space.s1) {
                name
                amountText
                bar
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
        } else {
            HStack(spacing: Space.s3) {
                name.lineLimit(1).frame(width: nameWidth, alignment: .leading)
                bar
                amountText.lineLimit(1).minimumScaleFactor(0.8).frame(width: amountWidth, alignment: .trailing)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
        }
    }

    private var name: some View {
        Text(verbatim: volume.group).font(.topsetFootnote).foregroundStyle(Palette.ink)
    }

    private var amountText: some View {
        Text(verbatim: Self.amount(volume)).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
    }

    private var label: Text {
        Text("\(volume.group), hard sets: \(Self.amount(volume))")
    }

    private var bar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.track)
                Capsule().fill(met ? Palette.statusUp : Palette.accent)
                    .frame(width: proxy.size.width * min(1, volume.sets / max(volume.target, 1)))
            }
        }
        .frame(height: 6)
    }

    private var met: Bool { volume.sets >= volume.target }

    /// "7, aim for 10"; just "12" once there, or for a muscle with no floor of its own, glutes or core.
    static func amount(_ volume: HomeData.Volume) -> String {
        let sets = whole(volume.sets)
        guard volume.sets < volume.target else { return sets }
        return String(localized: "\(sets), aim for \(whole(volume.target))")
    }

    /// Half sets round down while short, so a bar never reads as met early: "7".
    static func whole(_ sets: Double) -> String { "\(Int(sets.rounded(.down)))" }
}
