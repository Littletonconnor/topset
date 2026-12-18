import DesignSystem
import SwiftUI

/// What did I beat? The newest record, gold for the 24 hours after it.
struct RecordsWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "Records", systemImage: "star.fill", tint: Palette.record, size: size, corner: corner,
            verdict: verdict, event: isFresh
        ) {
            if let record = data.latestRecord {
                // The lift gets two lines and the set its own, shrinking before
                // it would ever cut off; a small widget leaves the RPE out.
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.name).font(.topsetCallout.weight(.semibold)).lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Text(verbatim: size == .small ? Self.loadAndReps(record.setText) : record.setText)
                        .numberStyle(.md).lineLimit(1).minimumScaleFactor(0.6)
                    if size != .small {
                        Text(record.date, format: .dateTime.month(.abbreviated).day()).font(.topsetFootnote)
                            .foregroundStyle(isFresh ? Palette.onRecord : Palette.ink2)
                    }
                }
                .foregroundStyle(isFresh ? Palette.onRecord : Palette.ink)
            } else {
                EmptyWidgetBody(sentence: "Beat a past best and it shows here.")
            }
        }
    }

    /// A small widget gives the record's day on the label's line.
    private var corner: String? {
        guard size == .small else { return nil }
        return data.latestRecord?.dayText
    }

    /// "65 × 11 @ 8" as "65 × 11".
    static func loadAndReps(_ setText: String) -> String {
        setText.components(separatedBy: " @ ").first ?? setText
    }

    private var isFresh: Bool {
        data.latestRecord.map { data.now.timeIntervalSince($0.date) < 86_400 } ?? false
    }

    private var verdict: Verdict? {
        guard data.latestRecord != nil else { return nil }
        return isFresh ? .up("New record") : .neutral("\(data.recordsThisMonth) this month")
    }
}

/// Is each muscle getting enough? Hard sets this week against the week's
/// target as one number and one bar, and the muscle furthest behind named in
/// the verdict. The large size lists every muscle. Never tonnage.
struct VolumeWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "Hard sets", systemImage: "square.stack.3d.up.fill", tint: Palette.accentText, size: size,
            corner: "This week", verdict: Self.verdict(data.volume)
        ) {
            if data.volume.isEmpty {
                EmptyWidgetBody(sentence: "Log a week of training to see sets per muscle.")
            } else if size == .large {
                VStack(spacing: Space.s2) {
                    ForEach(data.volume.prefix(9)) { VolumeBar(volume: $0) }
                }
            } else {
                VolumeTotal(volume: data.volume)
            }
        }
    }

    /// "Chest needs 3 more" for the muscle furthest behind, of the three the card is about.
    static func verdict(_ volume: [HomeData.Volume]) -> Verdict? {
        guard !volume.isEmpty else { return nil }
        let behind = volume.prefix(3).filter { $0.sets < $0.target }
        guard let most = behind.max(by: { $0.target - $0.sets < $1.target - $1.sets }) else { return .up("On track") }
        let short = Int((most.target - most.sets).rounded(.up))
        return .neutral("\(most.group) needs \(short) more")
    }
}

/// All hard sets this week against their targets: the number, then one bar.
private struct VolumeTotal: View {
    let volume: [HomeData.Volume]

    var body: some View {
        let sets = volume.reduce(0) { $0 + $1.sets }
        let target = volume.reduce(0) { $0 + $1.target }
        HStack(alignment: .center, spacing: Space.s4) {
            WidgetNumber(
                value: sets.formatted(.number.precision(.fractionLength(0))),
                unit: "of \(target.formatted(.number.precision(.fractionLength(0))))")
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.track)
                    Capsule().fill(Palette.accent).frame(width: proxy.size.width * min(1, sets / max(target, 1)))
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(Int(sets)) of \(Int(target)) hard sets this week")
    }
}

struct VolumeBar: View {
    let volume: HomeData.Volume

    var body: some View {
        HStack(spacing: Space.s2) {
            Text(volume.group).font(.topsetFootnote).lineLimit(1).frame(width: 84, alignment: .leading)
            GeometryReader { proxy in
                let scale = proxy.size.width / max(volume.target, volume.sets)
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.track)
                    Capsule().fill(met ? Palette.statusUp : Palette.accent).frame(width: scale * volume.sets)
                    Rectangle().fill(Palette.ink2).frame(width: 2).offset(x: scale * volume.target - 1)
                }
            }
            .frame(height: 8)
            Text(verbatim: "\(Int(volume.sets))/\(Int(volume.target))").font(.topsetFootnote).monospacedDigit()
                .foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(volume.group), \(Int(volume.sets)) of \(Int(volume.target)) sets")
    }

    private var met: Bool { volume.sets >= volume.target }
}
