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
/// scrolls with the widgets, so it never covers them; only at the
/// accessibility text sizes does Home hold its button at the foot of the
/// screen. Home leaves the card out while a workout runs: the workout bar above the tabs resumes it.
struct TodayCard: View {
    let today: HomeToday
    /// What this week changed about the day, and why: "Lighter day · Claude: Zero sleep".
    var note: String?
    let week: (now: Int, of: Int)?
    /// The program is in the easy week after a long break.
    var isEasyWeek = false
    let hasAI: Bool
    /// The workout to come as it would open: this week's sets, each lift's load, and whether it is a deload.
    var opening: OpeningDay?
    /// The workout cut to the time the lifter picked, in place of the whole one.
    var short: ShortWorkout?
    /// Two sets of each lift or all of them, under Start after time away.
    var easy: EasySets?
    /// The set to beat, under its lift in the lineup.
    var beat: TodayLineup.Beat?
    /// The week so far, for its bar.
    var bar: FinishWeek?
    let onRoute: (HomeRoute) -> Void
    /// At the accessibility text sizes See program moves under the eyebrow and lines may wrap.
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.skyTime) private var skyTime

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch picture {
            case .lift(let id):
                header(id, TrailLight(at: skyTime ?? .now))
                if showsProgramLink { programLink.padding(.horizontal, Space.s5).padding(.top, Space.s1) }
            case .week(let week):
                if !typeSize.isAccessibilitySize {
                    WeekLoadBar(
                        plates: week.plates.map {
                            LoadedBar.Plate(color: .blue, name: $0.name, gold: $0.newBest)
                        }, planned: week.planned, light: TrailLight(at: skyTime ?? .now))
                }
                heading.padding(.horizontal, Space.s5).padding(.top, typeSize.isAccessibilitySize ? Space.s5 : Space.s4)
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

    /// The whole workout on one floor, or the lift that starts it where there is only that to show.
    @ViewBuilder
    private func header(_ id: String, _ light: TrailLight) -> some View {
        let lifts = lineup?.prescriptions.map { WorkoutFloor.Lift($0.exerciseID, sets: $0.sets) } ?? []
        if lifts.count > 1 {
            SceneHeader(eyebrow: eyebrowText, title: title, light: light, below: WorkoutFloor.room) {
                WorkoutFloor(lifts, light: light)
            }
        } else {
            LiftSceneHeader(id, eyebrow: eyebrowText, title: title, light: light)
        }
    }

    /// The workout the card lists.
    private var lineup: ProgramDay? { today.lineupDay.map { short?.day ?? opening?.day ?? $0 } }

    /// At the accessibility text sizes the lifts run for screens, so Start
    /// leaves the card and Home holds it above the tab bar.
    static func pinsStart(_ today: HomeToday, at size: DynamicTypeSize) -> Bool {
        size.isAccessibilitySize && today.lineupDay != nil
    }

    /// What the card shows: the lift that starts the workout on it, or on a
    /// day that is done or off, the lifter's week as a bar. With friends the
    /// lifter's bar is on that card, so this one shows the next workout's lift.
    enum Picture: Equatable {
        case lift(String)
        case week(FinishWeek)
    }

    var picture: Picture {
        switch today {
        case .done, .weekDone, .rest, .off:
            if let bar, !bar.isShared, !bar.plates.isEmpty { return .week(bar) }
        case .noProgram, .again, .back, .ended, .startsLater, .today, .upNext: break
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
                TodayLineup(
                    day: short?.day ?? opening?.day ?? lineupDay, beat: beat, joined: opening?.joined ?? [:],
                    shown: TodayLineup.shown(of: lineupDay, beat: beat, under: detail)
                )
                .padding(.top, Space.s3)
                if let line = short?.leftOutLine {
                    Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Space.s3)
                }
            }
            buttons
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if !Self.pinsStart(today, at: typeSize) {
            TodayActions(today: today, hasAI: hasAI, minutes: short?.minutes, easy: easy, onRoute: onRoute)
                .padding(.top, Space.s4)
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
}
