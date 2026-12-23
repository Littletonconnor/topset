import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Today's card, under the week on Home. A picture leads it: the day's first
/// lift in the light of the hour, or once the day is done or off, the week's
/// bar. Topset owns it: the lifter never
/// moves or removes it, and its one blue button is the page's one action. A
/// day still to do lists its lifts with each one's starting weight, so the
/// lifter sees the workout before starting it; once today's is done, the next
/// workout takes its place, and what was lifted is in History. It
/// scrolls with the widgets, so it never covers them. Home leaves it out while
/// a workout runs: the workout bar above the tabs resumes it.
struct TodayCard: View {
    let today: HomeToday
    /// What this week changed about the day, and why: "Lighter day · Claude: Zero sleep".
    var note: String?
    let week: (now: Int, of: Int)?
    let hasAI: Bool
    /// The workout to come as it would open: this week's sets, each lift's load, and whether it is a deload.
    var opening: OpeningDay?
    /// The set to beat, under its lift in the lineup.
    var beat: TodayLineup.Beat?
    /// The week so far, for its bar.
    var bar: FinishWeek?
    let onRoute: (HomeRoute) -> Void
    /// At the accessibility text sizes See program moves under the eyebrow and lines may wrap.
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch picture {
            case .lift(let id):
                LiftSceneHeader(id, eyebrow: eyebrowText, title: title, light: TrailLight(at: .now))
                if showsProgramLink { programLink.padding(.horizontal, Space.s5).padding(.top, Space.s1) }
            case .week(let week):
                if !typeSize.isAccessibilitySize {
                    WeekLoadBar(
                        plates: week.plates.map {
                            LoadedBar.Plate(color: .blue, name: $0.name, gold: $0.newBest)
                        }, planned: week.planned)
                }
                heading.padding(.horizontal, Space.s5).padding(.top, typeSize.isAccessibilitySize ? Space.s5 : 0)
            }
            content
                .padding(.horizontal, Space.s5)
                .padding(.top, Space.s1)
                .padding(.bottom, Space.s5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    /// What the card shows: the lift that starts the workout on it, or on a
    /// day that is done or off, the lifter's week as a bar. With friends the
    /// week's bar is on their card, so this one shows the next workout's lift.
    enum Picture: Equatable {
        case lift(String)
        case week(FinishWeek)
    }

    var picture: Picture {
        switch today {
        case .done, .weekDone, .rest, .off:
            if let bar, !bar.isShared, !bar.plates.isEmpty { return .week(bar) }
        case .noProgram, .ended, .startsLater, .today, .upNext: break
        }
        return .lift(firstLift ?? "overhead-press")
    }

    /// The first lift of the workout to come.
    private var firstLift: String? {
        let next: ProgramDay? =
            switch today {
            case .rest(let next), .off(_, _, let next): next?.day
            default: opening?.day ?? today.lineupDay
            }
        return next?.prescriptions.first?.exerciseID
    }

    /// The eyebrow, with See program across from it, over the title.
    private var heading: some View {
        VStack(alignment: .leading, spacing: 0) {
            let large = typeSize.isAccessibilitySize
            let top =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s2))
            top {
                eyebrow.font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2).lineLimit(large ? 3 : 1)
                if !large { Spacer(minLength: 0) }
                if showsProgramLink { programLink.padding(.vertical, large ? 0 : -Space.s3) }
            }
            Text(title).font(.topsetTitle1).foregroundStyle(Palette.ink).lineLimit(large ? 4 : 1).minimumScaleFactor(
                0.8
            )
            .padding(.top, Space.s1)
        }
    }

    private var programLink: some View {
        Button {
            onRoute(.programs)
        } label: {
            HStack(spacing: 3) {
                Text("See program")
                Image(systemName: "chevron.right").font(.caption.weight(.bold))
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .font(.topsetCallout.weight(.semibold))
        .foregroundStyle(Palette.accentText)
        .buttonStyle(.plain)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            noteLine
            if let detail {
                Text(detail).font(isSentence ? .topsetBody : .topsetCallout).foregroundStyle(Palette.ink2)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 3).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s1)
            }
            if let lineupDay = today.lineupDay {
                TodayLineup(day: opening?.day ?? lineupDay, beat: beat).padding(.top, Space.s3)
            }
            buttons.padding(.top, Space.s4)
        }
    }

    /// What this week changed about the day, under its title.
    @ViewBuilder
    private var noteLine: some View {
        if let note = shownNote {
            Label(note, systemImage: "calendar.badge.clock")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 3).fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s1)
        }
    }

    private var buttons: some View {
        VStack(spacing: Space.s1) { actions }
    }

    @ViewBuilder
    private var actions: some View {
        switch today {
        case .today(let day, _), .upNext(let day, _, _):
            CardButton(verbatim: "Start \(day.name)", systemImage: "play.fill") { onRoute(.startDay(day)) }
        case .noProgram:
            CardButton("Build a program", systemImage: "list.bullet") { onRoute(.programs) }
            textButtons {
                Button("Empty workout", systemImage: "plus") { onRoute(.startWorkout) }
                Button("Ask your AI", systemImage: "sparkles") { onRoute(hasAI ? .programs : .connectAI) }
            }
        case .ended:
            CardButton("Start again on Monday", systemImage: "play.fill") { onRoute(.startAgain) }
            textButtons {
                Button("Build one for me") { onRoute(.newProgram(.forMe)) }
                Button("Edit first") { onRoute(.newProgram(.copy)) }
                Button("Write a new one") { onRoute(.newProgram(.build)) }
                if hasAI { Button("Ask your AI", systemImage: "sparkles") { onRoute(.newProgram(.ask)) } }
            }
        case .startsLater(let day, _):
            CardButton(verbatim: "Start \(day.name) now", .tinted, systemImage: "play.fill") { onRoute(.startDay(day)) }
        case .done(_, _, let next?), .weekDone(_, let next?):
            CardButton(verbatim: "Start \(next.day.name) now", .tinted, systemImage: "play.fill") {
                onRoute(.startDay(next.day))
            }
        case .rest, .done, .weekDone:
            CardButton("Train anyway", .tinted, systemImage: "play.fill") { onRoute(.startWorkout) }
        case .off(let day, let change, _):
            if case .moved = change.kind {
                CardButton(verbatim: "Start \(day.name) now", .tinted, systemImage: "play.fill") {
                    onRoute(.startDay(day))
                }
            } else {
                CardButton("Train anyway", .tinted, systemImage: "play.fill") { onRoute(.startWorkout) }
            }
        }
    }
}

extension TodayCard {
    /// The quieter choices under the card's one blue button, side by side.
    fileprivate func textButtons(@ViewBuilder _ buttons: () -> some View) -> some View {
        HStack(spacing: Space.s5) { buttons() }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(Palette.accentText)
            .buttonStyle(.plain)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .padding(.top, Space.s1)
    }
}
