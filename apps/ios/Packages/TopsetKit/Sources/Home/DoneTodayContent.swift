import DesignSystem
import SwiftUI
import Training

/// Today's card once the day's workout is done, as Fitness shows a finished
/// workout: the day's name opens what you lifted, then time, sets and the new
/// best as figures, and the next day under a hairline. Train anyway and See
/// program wait behind the card's ⋯, since neither is what today is about now.
struct DoneTodayContent: View {
    let eyebrow: String
    let title: String
    let next: String?
    let done: DoneToday
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: Space.s2) {
                Text(verbatim: eyebrow).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                    .lineLimit(1)
                Spacer(minLength: 0)
                MoreMenu(placement: .inline) { menu }
            }
            .padding(.vertical, -Space.s2)
            Button {
                onRoute(.day(key: done.key, date: done.date))
            } label: {
                VStack(alignment: .leading, spacing: Space.s3) {
                    HStack(spacing: Space.s2) {
                        Text(verbatim: title).font(.topsetTitle1).foregroundStyle(Palette.ink).lineLimit(2)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.topsetHeadline).foregroundStyle(Palette.ink3)
                    }
                    figures
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Opens today’s lifts"))
            .padding(.top, Space.s1)
            if let next {
                Divider().overlay(Palette.separator).padding(.top, Space.s4)
                Text(verbatim: next).font(.topsetCallout).foregroundStyle(Palette.ink2)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s3)
            }
        }
    }

    private var figures: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Space.s5) { figureList }
            VStack(alignment: .leading, spacing: Space.s3) { figureList }
        }
    }

    @ViewBuilder
    private var figureList: some View {
        StatFigure("Time", value: FigureText.duration(done.durationSeconds))
        StatFigure("Sets", value: "\(done.sets)")
        if let best = done.bestValue {
            HStack(alignment: .lastTextBaseline, spacing: Space.s1) {
                NewBestMark(.star)
                StatFigure(done.bests > 1 ? "New bests" : "New best", value: best)
            }
        }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Train anyway", systemImage: "play.fill") { onRoute(.startWorkout) }
        Button("See program", systemImage: "list.bullet.rectangle") { onRoute(.programs) }
    }
}
