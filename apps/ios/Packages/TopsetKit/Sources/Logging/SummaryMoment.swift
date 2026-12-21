import DesignSystem
import Store
import SwiftUI

/// The workout's one big moment, first on Workout complete. A new best leads
/// with the gold star; then a lifetime milestone in ink; then the biggest gain
/// on last time with a green arrow. With none of them, the week this workout
/// filled is the moment: days lifted of days planned, the week's discs and
/// what closes it. Under any other moment the week stays as one quiet line,
/// so every workout ends on the week it fed. The medal or today's disc grows
/// in as the workout-done chime plays; with Reduce Motion it fades.
struct SummaryMoment: View {
    let moment: WorkoutSummaryText.Moment?
    let week: WorkoutSummaryText.Week?

    @State private var shown = false

    var body: some View {
        Card {
            VStack(spacing: Space.s2) {
                if let moment {
                    medal(moment.kind)
                        .scaleEffect(shown ? 1 : 0.6)
                        .opacity(shown ? 1 : 0)
                        .motion(.enter, value: shown)
                        .padding(.bottom, Space.s1)
                    Text(verbatim: moment.title)
                        .font(.topsetTitle2)
                        .foregroundStyle(Palette.ink)
                    ForEach(moment.lines, id: \.self) { line in
                        Text(verbatim: line)
                            .font(.topsetBody)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                    if let week {
                        Divider().padding(.vertical, Space.s2)
                        HStack(spacing: Space.s3) {
                            SummaryWeekDiscs(days: week.days, size: 28, shown: shown)
                            Text(verbatim: week.short)
                                .font(.topsetBody.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(Palette.ink)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                } else if let week {
                    weekMoment(week)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .onAppear { shown = true }
    }

    private func weekMoment(_ week: WorkoutSummaryText.Week) -> some View {
        VStack(spacing: Space.s2) {
            Text("This week")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                Text(verbatim: week.number)
                    .numberStyle(.xl)
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                Text(verbatim: week.unit)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink2)
            }
            SummaryWeekDiscs(days: week.days, size: 34, shown: shown)
            if let line = week.line {
                Text(verbatim: line)
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
            }
        }
    }

    private func medal(_ kind: WorkoutSummaryText.Moment.Kind) -> some View {
        let symbol: String
        let tint: Color
        switch kind {
        case .best:
            symbol = "star.fill"
            tint = Palette.record
        case .gain:
            symbol = "arrow.up"
            tint = Palette.statusUp
        case .milestone:
            symbol = "medal"
            tint = Palette.ink
        }
        return Image(systemName: symbol)
            .font(.topsetSymbolEmpty.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: 76, height: 76)
            .background(kind == .milestone ? Palette.track : tint.opacity(0.16), in: .circle)
            .accessibilityHidden(true)
    }
}

/// The week's seven discs, Monday first, drawn like Home's week: filled for a
/// day lifted, a ring for a day planned. Today's disc fills last, as the
/// moment lands.
struct SummaryWeekDiscs: View {
    let days: [FinishWeek.Day]
    let size: CGFloat
    let shown: Bool

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(days) { day in
                let filled = day.lifted && (shown || !day.isToday)
                Text(verbatim: day.letter)
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(filled ? Palette.onAccent : (day.planned ? Palette.ink : Palette.ink3))
                    .frame(width: size, height: size)
                    .background { Circle().fill(filled ? Palette.accent : Color.clear) }
                    .overlay {
                        if !filled, day.planned { Circle().strokeBorder(Palette.track, lineWidth: 2) }
                    }
                    .scaleEffect(day.isToday && !shown ? 0.6 : 1)
                    .motion(.enter, value: shown)
            }
        }
        .accessibilityHidden(true)
    }
}
