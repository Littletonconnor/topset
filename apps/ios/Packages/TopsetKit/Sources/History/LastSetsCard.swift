import DesignSystem
import SwiftUI
import Training

/// Last time, set by set, big enough to read at arm's length: weight × reps,
/// RPE, and an arrow where a set beat the same set the session before.
/// Mid-workout it is Today: the sets logged so far, then last time's numbers
/// for the rest, the next one on a grey fill. Nothing here taps, so nothing is blue.
struct LastSetsCard: View {
    let title: LocalizedStringKey
    /// "Mon, Dec 7", or "vs last time, Dec 7" mid-workout.
    let trailing: String
    let rows: [LiftLog.SetRow]
    /// One line under the sets: the held set's next step, or today's record.
    var footer: String?
    /// The footer names a record: a gold dot leads it.
    var footerIsRecord = false

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.s2)
                    Text(verbatim: trailing).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                ForEach(rows) { row in
                    SetRowView(row: row)
                }
                if let footer {
                    Divider().overlay(Palette.separator)
                    HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                        if footerIsRecord {
                            Circle().fill(Palette.record).frame(width: 8, height: 8).accessibilityHidden(true)
                        }
                        Text(verbatim: footer)
                            .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

/// One set: its number, weight × reps, RPE, and ↑ when it beat the time before.
private struct SetRowView: View {
    let row: LiftLog.SetRow

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Text(verbatim: "\(row.index + 1)").font(.topsetFootnote).foregroundStyle(Palette.ink3)
                .frame(minWidth: 16, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: row.loadLb.map { loadText($0) } ?? "–").numberStyle(.sm)
                Text(verbatim: WeightUnit.current.symbol).font(.topsetFootnote).foregroundStyle(Palette.ink3)
                Text(verbatim: "× \(row.reps.map { "\($0)" } ?? "–")").numberStyle(.sm)
            }
            .foregroundStyle(isLater ? Palette.ink3 : Palette.ink)
            Spacer(minLength: Space.s2)
            trailing
        }
        .padding(.vertical, Space.s1)
        .padding(.horizontal, isNext ? Space.s2 : 0)
        .background {
            if isNext { RoundedRectangle(cornerRadius: Radius.sm).fill(Palette.fillControl) }
        }
        .padding(.horizontal, isNext ? -Space.s2 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    @ViewBuilder
    private var trailing: some View {
        switch row.state {
        case .done(let beat):
            if let rpe = row.rpe {
                Text(verbatim: "@ \(decimalText(rpe))").font(.topsetBody).foregroundStyle(Palette.ink2)
            }
            Image(systemName: "arrow.up").font(.topsetCallout.weight(.bold)).foregroundStyle(Palette.statusUp)
                .opacity(beat ? 1 : 0).frame(width: 18)
        case .next:
            Text("Next").font(.topsetCallout).foregroundStyle(Palette.ink)
        case .later:
            EmptyView()
        }
    }

    private var isNext: Bool { row.state == .next }
    private var isLater: Bool { row.state == .later }

    private var spoken: String {
        let set = "Set \(row.index + 1), \(row.loadLb.map { loadLabel($0) } ?? "") × \(row.reps ?? 0)"
        switch row.state {
        case .done(let beat):
            let rpe = row.rpe.map { ", RPE \(decimalText($0))" } ?? ""
            return set + rpe + (beat ? ", more than last time" : ", same as or under last time")
        case .next: return "Next: \(set), last time's numbers"
        case .later: return "Still to do: \(set)"
        }
    }
}
